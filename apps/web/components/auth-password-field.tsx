'use client';

import { useMemo, useState } from 'react';

type AuthPasswordFieldProps = {
  id: string;
  name: string;
  label: string;
  autoComplete: 'current-password' | 'new-password';
  minLength?: number;
  showStrength?: boolean;
};

export function AuthPasswordField({
  id,
  name,
  label,
  autoComplete,
  minLength,
  showStrength = false,
}: AuthPasswordFieldProps) {
  const [visible, setVisible] = useState(false);
  const [password, setPassword] = useState('');

  const checks = useMemo(
    () => [
      password.length >= (minLength ?? 8),
      /[a-z]/.test(password) && /[A-Z]/.test(password),
      /[0-9]/.test(password),
      /[^A-Za-z0-9]/.test(password),
    ],
    [password, minLength],
  );
  const strength = checks.filter(Boolean).length;

  return (
    <div>
      <label htmlFor={id} className="mb-1.5 block text-[13px] font-medium text-ink">
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          name={name}
          type={visible ? 'text' : 'password'}
          autoComplete={autoComplete}
          minLength={minLength}
          required
          value={password}
          onChange={(event) => setPassword(event.target.value)}
          className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 pr-20 text-sm text-ink transition-[border-color,box-shadow] focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/25"
        />
        <button
          type="button"
          onClick={() => setVisible((current) => !current)}
          aria-label={visible ? 'Hide password' : 'Show password'}
          aria-pressed={visible}
          className="absolute inset-y-0 right-3 my-auto h-9 rounded-md px-2 text-xs font-semibold text-muted transition-colors hover:text-accent focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent"
        >
          {visible ? 'Hide' : 'Show'}
        </button>
      </div>
      {showStrength && (
        <div className="mt-2 space-y-2" aria-live="polite">
          <div className="flex gap-1" aria-label={`Password strength: ${strength} of 4`}>
            {checks.map((passed, index) => (
              <span
                key={index}
                className={`h-1 flex-1 rounded-full ${passed ? 'bg-accent' : 'bg-line'}`}
              />
            ))}
          </div>
          <p className="text-xs text-muted-2">
            Use at least {minLength ?? 8} characters. A mix of upper- and lowercase letters,
            numbers and symbols makes your password stronger.
          </p>
        </div>
      )}
    </div>
  );
}
