import type { ReactNode } from 'react';

function inline(text: string, keyPrefix: string): ReactNode[] {
  const parts = text.split(/(\*\*[^*]+\*\*)/g);
  return parts.map((part, index) => {
    if (part.startsWith('**') && part.endsWith('**')) {
      return <strong key={`${keyPrefix}-${index}`}>{part.slice(2, -2)}</strong>;
    }
    return part;
  });
}

export function Markdown({ source }: { source: string }) {
  const lines = source.split('\n');
  const blocks: ReactNode[] = [];
  let list: string[] = [];
  let paragraph: string[] = [];

  const flushList = () => {
    if (list.length === 0) return;
    blocks.push(
      <ul key={`ul-${blocks.length}`} className="my-4 space-y-2 pl-5">
        {list.map((item, index) => (
          <li key={index} className="list-disc text-[15px] leading-relaxed text-muted">
            {inline(item, `li-${blocks.length}-${index}`)}
          </li>
        ))}
      </ul>,
    );
    list = [];
  };

  const flushParagraph = () => {
    if (paragraph.length === 0) return;
    const text = paragraph.join(' ');
    blocks.push(
      <p key={`p-${blocks.length}`} className="my-4 text-[15px] leading-relaxed text-muted">
        {inline(text, `p-${blocks.length}`)}
      </p>,
    );
    paragraph = [];
  };

  lines.forEach((raw, index) => {
    const line = raw.trimEnd();

    if (line.trim() === '' || line.trim() === '---') {
      flushParagraph();
      flushList();
      return;
    }

    if (/^#{1,6}\s/.test(line)) {
      flushParagraph();
      flushList();
      const level = line.match(/^#+/)?.[0].length ?? 1;
      const text = line.replace(/^#+\s*/, '');
      if (level === 1) {
        blocks.push(
          <h2 key={`h-${index}`} className="mt-10 font-display text-[28px] leading-tight tracking-tight text-heading first:mt-0">
            {inline(text, `h-${index}`)}
          </h2>,
        );
      } else if (level === 2) {
        blocks.push(
          <h3 key={`h-${index}`} className="mt-8 text-base font-semibold text-heading">
            {inline(text, `h-${index}`)}
          </h3>,
        );
      } else {
        blocks.push(
          <h4 key={`h-${index}`} className="mt-6 text-sm font-semibold uppercase tracking-wide text-ink">
            {inline(text, `h-${index}`)}
          </h4>,
        );
      }
      return;
    }

    if (/^[-*]\s/.test(line)) {
      flushParagraph();
      list.push(line.replace(/^[-*]\s*/, ''));
      return;
    }

    paragraph.push(line.trim());
  });

  flushParagraph();
  flushList();

  return <div>{blocks}</div>;
}
