# Conventions

## Guards (added after a mistake repeated)
- Report a test, build or fix as passing only after running it in the same task; quote the command and its result, and write "Not verified:" otherwise.
- Report a test, build or fix as passing only after running it in the same task; quote the command and its result.
- Before finishing, stop the servers and background commands you started; long-lived work goes in a job or the preview.
- Never report success while a current check fails; name the failing check in the final message.
- Before calling UI work done, render it in the browser at 390px and 1280px and check overflow, clipped text, overlap and contrast.
