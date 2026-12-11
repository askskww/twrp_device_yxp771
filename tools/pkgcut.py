import re, sys

P = 'workspace/vendor/twrp/config/packages.mk'
DROP = ['bash', 'htop', 'lsof', 'nano', 'vim', 'openvpn', 'powertop', 'e2fsck']

try:
    s = open(P, encoding='utf-8').read()
except Exception as e:
    print('::error::cannot read packages.mk: %s' % e)
    sys.exit(1)

n0 = len(s)
removed = []

for name in DROP:
    # 匹配：可选前导空白 + 包名 + 可选空白 + 反斜杠（行尾续行）
    pat = re.compile(r'^[ \t]*' + re.escape(name) + r'[ \t]*\\[ \t]*\n', re.M)
    s2, cnt = pat.subn('', s)
    if cnt:
        s = s2
        removed.append('%s x%d' % (name, cnt))

# 清理可能变成孤立的续行反斜杠行
s = re.sub(r'^[ \t]*\\[ \t]*\n', '', s, flags=re.M)
# 清掉空的双续行
s = re.sub(r'\\[ \t]*\n[ \t]*\\[ \t]*\n', '\\\n', s)

open(P, 'w', encoding='utf-8').write(s)

print('removed: %s' % (', '.join(removed) if removed else 'NOTHING'))
print('bytes: %d -> %d (saved %d)' % (n0, len(s), n0 - len(s)))
if n0 == len(s):
    print('::warning::packages.mk unchanged, slim did not work')
