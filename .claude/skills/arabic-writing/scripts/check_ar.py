"""Check Arabic exercise instruction files, and scan Arabic text for tells.

usage:
  python check_ar.py                      # every exercise_instructions_ar_*.dart
  python check_ar.py exercise_instructions_ar_3.dart [more files ...]
  python check_ar.py --arb                # also scan lib/l10n/app_ar.arb

Run it from anywhere inside the repository. For each instruction file it
verifies what the tests rely on (same slugs and order as git HEAD, every slug
in the seed, step count equal to the English, no blank step) and prints how
often each stock phrase of literal translation appears, before (git HEAD)
and now. Exit code 1 if a structural check fails; phrase counts never fail
the run, because a phrase can be legitimate (in a doc comment, or quoted).
"""
import glob
import json
import os
import re
import subprocess
import sys

sys.stdout.reconfigure(encoding='utf-8')

DOMAIN = 'lib/features/library/domain/'
STRING = r"'((?:[^'\\]|\\.)*)'"

# Stock phrases of literal translation, and the term each should give way to.
TELLS = {
    'هذه هي وضعية البداية': 'drop it; the step is the starting position',
    'وضعية البداية': 'usually droppable ("إلى البداية" if needed)',
    'نصيحة:': 'fold the tip into the sentence',
    'يجب أن': 'imperative or plain statement',
    'اعصر': 'شدّ / اقبض',
    'مع الزفير': 'breathing once per exercise at most',
    'مع الشهيق': 'breathing once per exercise at most',
    'أثناء الزفير': 'breathing once per exercise at most',
    'أثناء الشهيق': 'breathing once per exercise at most',
    'بالعدد الموصى به': 'a real cue instead of a stock closer',
    'بالعدد المحدد': 'a real cue instead of a stock closer',
    'كرّر للعدد المطلوب': 'a real cue instead of a stock closer',
    'العضلة ذات الرأسين': 'البايسبس',
    'العضلة ثلاثية الرؤوس': 'الترايسبس',
    'المهم أن': 'say it plainly',
    'من الجدير بالذكر': 'cut',
    'قدر الإمكان': 'cut unless it carries meaning',
    'بشكل ': '"بشكل + adjective" -> an adverb or cut',
    'تمامًا': 'keep only where it carries meaning',
    'دامبل': 'الدمبل',
    'مقعد الواعظ': 'مقعد البايسبس',
    'الغطس': 'المتوازي (dips)',
    'قرفصاء ': 'سكوات in exercise names',
}


def repo_root():
    out = subprocess.run(['git', 'rev-parse', '--show-toplevel'],
                         capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit('Run this inside the Ironyx repository.')
    return out.stdout.strip()


def parse(text):
    """slug -> steps, splitting on the exercise key lines.

    Handles one-line empty lists (`'slug': <String>[],`).
    """
    text = text.replace('\r\n', '\n')
    keys = list(re.finditer(r"^  '([a-z0-9-]+)': <String>\[", text, re.M))
    out = {}
    for i, m in enumerate(keys):
        end = keys[i + 1].start() if i + 1 < len(keys) else len(text)
        chunk = text[m.end():end]
        if chunk.lstrip().startswith(']'):
            out[m.group(1)] = []
            continue
        close = chunk.find('\n  ],')
        if close >= 0:
            chunk = chunk[:close]
        out[m.group(1)] = re.findall(r"\n\s+" + STRING + r",?", chunk)
    return out


def head_version(root, rel):
    out = subprocess.run(['git', 'show', 'HEAD:' + rel], cwd=root,
                         capture_output=True, text=True, encoding='utf-8')
    return out.stdout if out.returncode == 0 else ''


def counts(text):
    return {t: text.count(t) for t in TELLS}


def report_tells(before, now):
    shown = False
    for t, hint in TELLS.items():
        if before[t] or now[t]:
            if not shown:
                print('  stock phrases (HEAD -> now):')
                shown = True
            print(f'    {t}: {before[t]} -> {now[t]}   [{hint}]')


def main():
    root = repo_root()
    args = [a for a in sys.argv[1:] if a != '--arb']
    seed = json.load(open(os.path.join(root, 'assets/data/exercises_seed.json'),
                          encoding='utf-8'))
    steps_by_slug = {e['slug']: len(e['instructions']) for e in seed['exercises']}
    files = args or sorted(os.path.basename(p) for p in glob.glob(
        os.path.join(root, DOMAIN, 'exercise_instructions_ar_*.dart')))

    ok = True
    for name in files:
        rel = DOMAIN + name
        text = open(os.path.join(root, rel), encoding='utf-8').read()
        head = head_version(root, rel)
        parsed = parse(text)
        print('==', name, 'exercises:', len(parsed))
        if head and list(parse(head)) != list(parsed):
            ok = False
            print('  ERROR slugs or their order differ from git HEAD')
        for slug, steps in parsed.items():
            if slug not in steps_by_slug:
                ok = False
                print('  ERROR unknown slug', slug)
                continue
            if len(steps) != steps_by_slug[slug]:
                ok = False
                print(f'  ERROR {slug}: {len(steps)} steps, English has {steps_by_slug[slug]}')
            for i, s in enumerate(steps, 1):
                if not s.strip():
                    ok = False
                    print(f'  ERROR {slug} step {i} is blank')
        report_tells(counts(head), counts(text))

    if '--arb' in sys.argv:
        rel = 'lib/l10n/app_ar.arb'
        text = open(os.path.join(root, rel), encoding='utf-8').read()
        json.loads(text)  # a broken ARB fails loudly here
        print('==', rel, '(valid JSON)')
        report_tells(counts(head_version(root, rel)), counts(text))

    print('RESULT:', 'OK' if ok else 'PROBLEMS')
    sys.exit(0 if ok else 1)


if __name__ == '__main__':
    main()
