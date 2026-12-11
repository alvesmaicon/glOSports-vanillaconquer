/* isoextract: copies one file out of an ISO 9660 image, for the game's CDs.
 *   isoextract <image.iso> <path in the image> <file to write>
 *   isoextract <image.iso>   prints the image's volume label (the Allied disc's is CD1, the Soviet one's CD2)
 * The path is matched without case and without the ";1" version (INSTALL/REDALERT.MIX).
 * Prints "<percent>" lines on stdout while it copies. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

#define SECTOR 2048

static FILE *iso;

static int read_at(uint64_t off, void *buf, size_t n)
{
	return fseeko(iso, (off_t)off, SEEK_SET) == 0 && fread(buf, 1, n, iso) == n;
}

static uint32_t le32(const uint8_t *p)
{
	return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24;
}

/* an entry of the directory at extent ext (size bytes) named name, or 0 */
static int find(uint32_t ext, uint32_t size, const char *name, size_t len, uint32_t *out_ext, uint32_t *out_size,
	int *is_dir)
{
	uint8_t *d = malloc(size);
	int found = 0;
	if (!d || !read_at((uint64_t)ext * SECTOR, d, size)) {
		free(d);
		return 0;
	}
	for (uint32_t i = 0; i < size && !found;) {
		uint8_t l = d[i];
		if (l == 0) { /* records don't cross sectors: the rest of this one is padding */
			i = (i / SECTOR + 1) * SECTOR;
			continue;
		}
		const char *n = (const char *)d + i + 33;
		size_t nl = d[i + 32];
		const char *semi = memchr(n, ';', nl); /* drop the ";1" version */
		if (semi)
			nl = (size_t)(semi - n);
		if (nl && n[nl - 1] == '.')
			nl--;
		if (nl == len && strncasecmp(n, name, len) == 0) {
			*out_ext = le32(d + i + 2);
			*out_size = le32(d + i + 10);
			*is_dir = d[i + 25] & 2;
			found = 1;
		}
		i += l;
	}
	free(d);
	return found;
}

int main(int argc, char **argv)
{
	uint8_t pvd[SECTOR];
	uint32_t ext, size;
	int dir = 1;
	if (argc != 2 && argc != 4) {
		fprintf(stderr, "usage: isoextract <image.iso> <path in the image> <file to write>\n");
		return 2;
	}
	iso = fopen(argv[1], "rb");
	if (!iso || !read_at(16 * SECTOR, pvd, SECTOR) || pvd[0] != 1 || memcmp(pvd + 1, "CD001", 5) != 0) {
		fprintf(stderr, "isoextract: %s is not an ISO 9660 image\n", argv[1]);
		return 1;
	}
	if (argc == 2) {
		int n = 32;
		while (n && pvd[40 + n - 1] == ' ')
			n--;
		printf("%.*s\n", n, (const char *)pvd + 40);
		return 0;
	}
	ext = le32(pvd + 156 + 2);
	size = le32(pvd + 156 + 10);
	for (const char *p = argv[2]; *p;) {
		const char *s = strchr(p, '/');
		size_t len = s ? (size_t)(s - p) : strlen(p);
		if (!dir || !find(ext, size, p, len, &ext, &size, &dir)) {
			fprintf(stderr, "isoextract: no %s in %s\n", argv[2], argv[1]);
			return 1;
		}
		p += len + (s ? 1 : 0);
	}
	if (dir) {
		fprintf(stderr, "isoextract: %s is a folder\n", argv[2]);
		return 1;
	}
	FILE *out = fopen(argv[3], "wb");
	static uint8_t buf[1 << 20];
	int last = -1;
	if (!out || fseeko(iso, (off_t)ext * SECTOR, SEEK_SET) != 0) {
		fprintf(stderr, "isoextract: can't write %s\n", argv[3]);
		return 1;
	}
	for (uint32_t done = 0; done < size;) {
		size_t n = size - done < sizeof(buf) ? size - done : sizeof(buf);
		if (fread(buf, 1, n, iso) != n || fwrite(buf, 1, n, out) != n) {
			fprintf(stderr, "isoextract: copying %s failed\n", argv[2]);
			fclose(out);
			remove(argv[3]);
			return 1;
		}
		done += n;
		int pct = (int)((uint64_t)done * 100 / size);
		if (pct != last) {
			printf("%d\n", pct);
			fflush(stdout);
			last = pct;
		}
	}
	if (fclose(out) != 0) {
		remove(argv[3]);
		return 1;
	}
	return 0;
}
