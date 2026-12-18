import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

for (let phase = 1; phase <= 6; phase++) {
  const script = fileURLToPath(new URL(`./test_phase${phase}_emulators.mjs`, import.meta.url));
  const result = spawnSync(process.execPath, [script], {
    stdio: 'inherit',
    env: { ...process.env, CHECK_FUNCTIONS: phase === 5 ? '1' : '' },
  });
  if (result.error) throw result.error;
  if (result.status !== 0) process.exit(result.status ?? 1);
}
console.log('All Neighborly Firebase emulator checks passed.');
