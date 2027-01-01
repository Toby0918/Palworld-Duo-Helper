"""Compare user-facing tables with the offline model, including HTML filters."""
from pathlib import Path
import html
import re

docs = Path(__file__).resolve().parents[1] / 'docs'
expected = {}
for line in Path('scope.tsv').read_text('utf8').splitlines():
    n, key, name, targets, duo, _, value = line.split('\t')
    if duo == '双人':
        group = '双人'
    elif '同伴帕鲁' in targets:
        group = '附近 AI'
    elif targets == '房主':
        group = '房主个人'
    else:
        group = '规则或数据'
    expected[int(n)] = (name, key, value or '—', group)
assert set(expected) == set(range(1, 49))
assert sum(row[3] == '双人' for row in expected.values()) == 20


def markdown(text):
    for line in text.splitlines():
        if re.match(r'^\|\s*\d+', line):
            n, name, key, value, group, _ = (x.strip() for x in line.strip('|').split('|'))
            group = group.strip('*')
            group = {'规则': '规则或数据', '房主': '房主个人'}.get(group, group)
            yield int(n), (name, key.strip('`'), value, group)


def offline(text):
    for group, row in re.findall(r'<tr data-group="([^"]*)">(.*?)</tr>', text, re.S):
        n, name, key, scope, value, _ = [
            html.unescape(re.sub('<[^>]+>', '', x)).strip()
            for x in re.findall('<td>(.*?)</td>', row, re.S)]
        assert scope == group, f'offline.html #{n} 范围与筛选分组不同'
        yield int(n), (name, key, value, scope)


def verify(filename, rows):
    seen = set()
    for n, row in rows:
        assert n in expected, f'{filename} #{n} 未知编号'
        assert n not in seen, f'{filename} #{n} 重复编号'
        seen.add(n)
        for field, actual, wanted in zip(('名称', '快捷键', '默认值', '范围'), row, expected[n]):
            assert actual == wanted, f'{filename} #{n} {field}: {actual!r} != {wanted!r}'
    assert seen == expected.keys(), f'{filename} 缺少编号 {sorted(expected.keys()-seen)}'


for filename, parse in [('HOTKEYS.md', markdown), ('offline.html', offline)]:
    rows = list(parse((docs / filename).read_text('utf-8-sig')))
    verify(filename, rows)
    n, row = rows[0]
    for bad, reason in [(rows[1:], '缺少编号'), (rows + rows[:1], '重复编号'),
                        ([(n, (row[0], '?', *row[2:]))] + rows[1:], '快捷键'),
                        ([(n, (*row[:3], '?'))] + rows[1:], '范围')]:
        try:
            verify(filename, bad)
        except AssertionError as error:
            assert reason in str(error)
        else:
            raise AssertionError(f'{filename} 未发现{reason}错误')
print('PASS Markdown and offline HTML: 48 rows, 20 duo, names, keys, defaults and scope')
