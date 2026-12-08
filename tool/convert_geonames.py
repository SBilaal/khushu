import csv, sys, os
raw, out = sys.argv[1], sys.argv[2]
countries = {}
for line in open(os.path.join(raw, 'countryInfo.txt'), encoding='utf-8'):
    if line.startswith('#') or not line.strip(): continue
    p = line.rstrip('\n').split('\t')
    countries[p[0]] = p[4]
admin1 = {}
for line in open(os.path.join(raw, 'admin1CodesASCII.txt'), encoding='utf-8'):
    p = line.rstrip('\n').split('\t')
    if len(p) >= 2: admin1[p[0]] = p[1]
rows = []; skipped = 0
for line in open(os.path.join(raw, 'cities15000.txt'), encoding='utf-8'):
    p = line.rstrip('\n').split('\t')
    gid, name, ascii_name, lat, lon, cc, a1, pop, tz = p[0], p[1], p[2], p[4], p[5], p[8], p[10], p[14], p[17]
    if not tz or cc not in countries or not lat or not lon:
        skipped += 1; continue
    clean = lambda s: s.replace('\t', ' ').strip()
    rows.append((int(pop or 0), [gid, clean(name), clean(ascii_name), clean(admin1.get(f'{cc}.{a1}', '')), clean(countries[cc]), cc, f'{float(lat):.5f}', f'{float(lon):.5f}', tz, str(int(pop or 0))]))
rows.sort(key=lambda r: (-r[0], r[1][1]))
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, 'w', encoding='utf-8', newline='\n') as f:
    f.write('# GeoNames cities15000, https://www.geonames.org, CC BY 4.0. Columns: geonameId name asciiName region country countryCode latitude longitude timeZone population\n')
    for _, r in rows: f.write('\t'.join(r) + '\n')
print('written', len(rows), 'skipped', skipped, 'bytes', os.path.getsize(out))
