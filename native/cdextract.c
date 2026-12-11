/* cdextract: files out of one of the game's CDs, an ISO 9660 image as it is or inside EA's RAR (libarchive).
 *   cdextract <cd.iso|cd.rar>                                  prints the image's volume label (CD1 Allied, CD2 Soviet)
 *   cdextract <cd.iso|cd.rar> <path in the image> <file> ...   writes each path to its file, in one pass
 * Paths are matched without case and without the ";1" version (INSTALL/REDALERT.MIX). The image is read only
 * forward, as a RAR can only be, so a file stored before the folder that lists it can't be had. Prints "<percent>"
 * lines on stdout while it copies. */
#include <archive.h>
#include <archive_entry.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

#define SECTOR 2048
#define MAX_ITEMS 64

static const char *image;
static FILE *iso;
static struct archive *ar;
static uint64_t pos, span;
static int last = -1;

struct item {
	uint32_t ext, size;
	int target; /* -1: a folder */
	char path[256];
};
static struct item items[MAX_ITEMS];
static int nitems;

static int ntargets;
static char **paths, **files;
static FILE **outs;

static void progress(void)
{
	if (!span)
		return;
	int pct = (int)(pos >= span ? 100 : pos * 100 / span);
	if (pct > last) {
		printf("%d\n", pct);
		fflush(stdout);
		last = pct;
	}
}

static int src_read(void *buf, size_t n)
{
	if (ar) {
		for (size_t got = 0; got < n;) {
			la_ssize_t r = archive_read_data(ar, (char *)buf + got, n - got);
			if (r <= 0)
				return 0;
			got += (size_t)r;
		}
	} else if (fread(buf, 1, n, iso) != n) {
		return 0;
	}
	pos += n;
	progress();
	return 1;
}

static int src_skip(uint64_t to)
{
	static uint8_t junk[1 << 16];
	if (to < pos)
		return 0;
	if (!ar) {
		if (fseeko(iso, (off_t)to, SEEK_SET) != 0)
			return 0;
		pos = to;
		return 1;
	}
	while (pos < to) {
		size_t n = to - pos < sizeof(junk) ? (size_t)(to - pos) : sizeof(junk);
		if (!src_read(junk, n))
			return 0;
	}
	return 1;
}

static int has_suffix(const char *s, const char *suffix)
{
	size_t a = strlen(s), b = strlen(suffix);
	return a >= b && strcasecmp(s + a - b, suffix) == 0;
}

/* the image itself, or the first .iso in a RAR */
static int open_image(void)
{
	uint8_t magic[7] = {0};
	FILE *f = fopen(image, "rb");
	if (!f)
		return 0;
	size_t n = fread(magic, 1, sizeof(magic), f);
	if (n < 4 || memcmp(magic, "Rar!", 4) != 0) {
		iso = f;
		return 1;
	}
	fclose(f);
	struct archive_entry *e;
	ar = archive_read_new();
	archive_read_support_format_rar(ar);
	archive_read_support_format_rar5(ar);
	if (archive_read_open_filename(ar, image, 1 << 16) != ARCHIVE_OK)
		return 0;
	while (archive_read_next_header(ar, &e) == ARCHIVE_OK)
		if (has_suffix(archive_entry_pathname(e), ".iso"))
			return 1;
	return 0;
}

static uint32_t le32(const uint8_t *p)
{
	return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24;
}

static int add(uint32_t ext, uint32_t size, int target, const char *path)
{
	if (nitems == MAX_ITEMS)
		return 0;
	struct item *it = &items[nitems++];
	it->ext = ext;
	it->size = size;
	it->target = target;
	snprintf(it->path, sizeof(it->path), "%s", path);
	return 1;
}

/* the entries of a folder that lead to a target: its subfolders on a target's path, and the targets themselves */
static int list(const uint8_t *d, uint32_t size, const char *dir)
{
	for (uint32_t i = 0; i < size;) {
		uint8_t l = d[i];
		if (l == 0) { /* records don't cross sectors: the rest of this one is padding */
			i = (i / SECTOR + 1) * SECTOR;
			continue;
		}
		if (l < 34 || i + l > size)
			return 0;
		const char *n = (const char *)d + i + 33;
		size_t nl = d[i + 32];
		const char *semi = memchr(n, ';', nl); /* drop the ";1" version */
		if (semi)
			nl = (size_t)(semi - n);
		if (nl && n[nl - 1] == '.')
			nl--;
		char path[256];
		if (nl && !(nl == 1 && (n[0] == 0 || n[0] == 1)))
			snprintf(path, sizeof(path), "%.100s%s%.*s", dir, *dir ? "/" : "", (int)(nl > 100 ? 100 : nl), n);
		else
			path[0] = 0;
		for (int t = 0; path[0] && t < ntargets; t++) {
			size_t pl = strlen(path);
			if (d[i + 25] & 2) {
				if (strncasecmp(paths[t], path, pl) == 0 && paths[t][pl] == '/') {
					if (!add(le32(d + i + 2), le32(d + i + 10), -1, path))
						return 0;
					break;
				}
			} else if (strcasecmp(paths[t], path) == 0) {
				if (!add(le32(d + i + 2), le32(d + i + 10), t, path))
					return 0;
			}
		}
		i += l;
	}
	return 1;
}

/* the target files' end in the image, once no folder is left to read */
static void update_span(void)
{
	uint64_t end = 0;
	for (int i = 0; i < nitems; i++) {
		if (items[i].target < 0)
			return;
		uint64_t e = (uint64_t)items[i].ext * SECTOR + items[i].size;
		if (e > end)
			end = e;
	}
	span = end;
}

static int copy(FILE *out, uint32_t size)
{
	static uint8_t buf[1 << 16];
	for (uint32_t done = 0; done < size;) {
		size_t n = size - done < sizeof(buf) ? size - done : sizeof(buf);
		if (!src_read(buf, n) || fwrite(buf, 1, n, out) != n)
			return 0;
		done += (uint32_t)n;
	}
	return 1;
}

static int fail(const char *what)
{
	fprintf(stderr, "cdextract: %s: %s\n", image, what);
	for (int t = 0; t < ntargets; t++)
		if (outs && outs[t]) {
			fclose(outs[t]);
			remove(files[t]);
		}
	return 1;
}

int main(int argc, char **argv)
{
	uint8_t pvd[SECTOR];
	if (argc < 2 || argc % 2 != 0) {
		fprintf(stderr, "usage: cdextract <cd.iso|cd.rar> [<path in the image> <file to write>]...\n");
		return 2;
	}
	image = argv[1];
	if (!open_image())
		return fail("not a CD image, nor a RAR with one");
	if (!src_skip(16 * SECTOR) || !src_read(pvd, SECTOR) || pvd[0] != 1 || memcmp(pvd + 1, "CD001", 5) != 0)
		return fail("not an ISO 9660 image");
	if (argc == 2) {
		int n = 32;
		while (n && pvd[40 + n - 1] == ' ')
			n--;
		printf("%.*s\n", n, (const char *)pvd + 40);
		return 0;
	}
	ntargets = (argc - 2) / 2;
	paths = calloc(ntargets, sizeof(*paths));
	files = calloc(ntargets, sizeof(*files));
	outs = calloc(ntargets, sizeof(*outs));
	for (int t = 0; t < ntargets; t++) {
		paths[t] = argv[2 + 2 * t];
		files[t] = argv[3 + 2 * t];
	}
	add(le32(pvd + 156 + 2), le32(pvd + 156 + 10), -1, "");
	int found = 0;
	while (nitems) {
		int k = 0;
		for (int i = 1; i < nitems; i++)
			if (items[i].ext < items[k].ext)
				k = i;
		struct item it = items[k];
		items[k] = items[--nitems];
		if (!src_skip((uint64_t)it.ext * SECTOR))
			return fail("a file comes before its folder, can't read it forward");
		if (it.target < 0) {
			uint8_t *d = malloc(it.size);
			if (!d || !src_read(d, it.size) || !list(d, it.size, it.path)) {
				free(d);
				return fail("can't read a folder of the image");
			}
			free(d);
		} else {
			FILE *out = outs[it.target] = fopen(files[it.target], "wb");
			if (!out || !copy(out, it.size))
				return fail("copying failed");
			if (fclose(out) != 0) {
				outs[it.target] = NULL;
				remove(files[it.target]);
				return fail("writing failed");
			}
			outs[it.target] = NULL;
			found++;
		}
		update_span();
		progress();
	}
	if (found != ntargets)
		return fail("a file isn't in the image");
	if (last < 100)
		printf("100\n");
	return 0;
}
