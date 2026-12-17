'use client';

export function SkipToContent() {
  return (
    <a
      href="#main"
      className="skip-to-content"
      onClick={(event) => {
        const target = document.getElementById('main');
        if (!target) return;
        event.preventDefault();
        target.setAttribute('tabindex', '-1');
        target.focus();
        target.scrollIntoView({ block: 'start' });
      }}
    >
      Skip to main content
    </a>
  );
}
