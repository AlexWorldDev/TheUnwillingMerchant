"""Compile the authored banks, preserving legacy definition indices for saves."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'Tools/TownSource'
base = json.loads((SOURCE / 'stories.json').read_text(encoding='utf-8'))
stories = base['stories'] + json.loads((SOURCE / 'extra-stories-v3.json').read_text(encoding='utf-8'))
events = base['events'] + json.loads((SOURCE / 'extra-events-v3.json').read_text(encoding='utf-8'))
assert len(stories) == 150 and len(events) == 100
for bank in (stories, events):
    assert len({d['id'] for d in bank}) == len(bank)
for d in stories:
    assert len(d['lines']) == 4 and len(d['choices']) == 2
    if d['id'] == 'linen_debt':
        d['lines'] = [s.replace('Не думала', 'Не верится') for s in d['lines']]
    if d.get('action') not in (None, 'donate', 'lend'):
        # The extra question reveals this story's own detail, never a shared UI tutorial.
        d['ask'] = d['lines'][1] + ' ' + {
            'mediate': 'Мне важно, чтобы мы после этого могли смотреть друг другу в глаза.',
            'investigate': 'Слухов уже хватает. Я хочу добраться до того, что случилось на самом деле.',
            'witness': 'Твоё слово услышат. Моё сейчас всякий понимает как ему удобно.',
            'trade': 'Давай сначала посмотрим вещь. Дальше договоримся.'
        }.get(d.get('action'), '')
text = 'extends RefCounted\n## Authored content; compile with Tools/compile_town_content.py.\n'
text += 'const STORIES=' + json.dumps(stories, ensure_ascii=False, indent=1) + '\n'
text += 'const EVENTS=' + json.dumps(events, ensure_ascii=False, indent=1) + '\n'
(ROOT / 'scripts/town_content.gd').write_text(text, encoding='utf-8')
print(f'Compiled {len(stories)} family arcs and {len(events)} city events')
