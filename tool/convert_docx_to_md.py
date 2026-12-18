#!/usr/bin/env python3
from docx import Document
from pathlib import Path

def convert(docx_path: Path, md_path: Path):
    doc = Document(docx_path)
    parts = []
    for para in doc.paragraphs:
        style = para.style.name if para.style is not None else ''
        text = para.text.strip()
        if not text:
            parts.append('')
            continue
        if style.startswith('Heading 1') or style.lower().startswith('heading 1'):
            parts.append(f'# {text}')
        elif style.startswith('Heading 2') or style.lower().startswith('heading 2'):
            parts.append(f'## {text}')
        else:
            parts.append(text)

    md = '\n\n'.join(parts).strip() + '\n'
    md_path.write_text(md, encoding='utf-8')

def main():
    base = Path(__file__).resolve().parents[1]
    assets = base / 'assets'
    inputs = {
        assets / 'APP Privacy Policy.docx': base / 'assets' / 'legal' / 'privacy_policy.md',
        assets / 'APP About Us.docx': base / 'assets' / 'legal' / 'about.md',
        assets / 'App Terms of Service.docx': base / 'assets' / 'legal' / 'terms_of_service.md',
    }

    for src, dst in inputs.items():
        if not src.exists():
            print(f'MISSING: {src}')
            continue
        print(f'Converting {src.name} -> {dst.relative_to(base)}')
        convert(src, dst)

if __name__ == '__main__':
    main()
