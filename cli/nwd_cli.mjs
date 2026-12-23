#!/usr/bin/env node
/**
 * NWD Drilling Operations Suite — Command-Line Interface (CLI)
 *
 * Usage:
 *   set NWD_API_TOKEN=<token>   (or pass --token <token>)
 *   node cli/nwd_cli.mjs health
 *   node cli/nwd_cli.mjs state
 *   node cli/nwd_cli.mjs rigs
 *   node cli/nwd_cli.mjs audit
 *   node cli/nwd_cli.mjs set --mw 11.4 --spm 82 --op Drilling
 *   node cli/nwd_cli.mjs optimal-spm
 *   node cli/nwd_cli.mjs move --ft 93 --stands -1
 *   node cli/nwd_cli.mjs journal --summary "Drilling ahead smoothly"
 *   node cli/nwd_cli.mjs calc kill_sheet --omwPpg 10.8 --sidppPsi 450 --tvdFt 8350
 */

const args = process.argv.slice(2);
const cmd = args[0] || 'help';

function getFlag(name, fallback = undefined) {
  const idx = args.indexOf(`--${name}`);
  if (idx !== -1 && idx + 1 < args.length) return args[idx + 1];
  return fallback;
}

const baseUrl = (getFlag('url', process.env.NWD_API_URL || 'http://127.0.0.1:8765')).replace(/\/$/, '');
const token = getFlag('token', process.env.NWD_API_TOKEN || '');

async function api(method, path, body = undefined) {
  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json();
  console.log(JSON.stringify(data, null, 2));
  if (!res.ok) process.exit(1);
}

try {
  switch (cmd) {
    case 'health':
      await api('GET', '/api/v1/health');
      break;
    case 'state':
      await api('GET', '/api/v1/state');
      break;
    case 'rigs':
      await api('GET', '/api/v1/rigs');
      break;
    case 'audit':
      await api('POST', '/api/v1/audit', {});
      break;
    case 'optimal-spm':
      await api('POST', '/api/v1/control', { action: 'apply_optimal_spm', params: {} });
      break;
    case 'set': {
      const params = {};
      if (getFlag('mw')) params.mudWeightPpg = Number(getFlag('mw'));
      if (getFlag('spm')) params.spm = Number(getFlag('spm'));
      if (getFlag('op')) params.currentOperation = getFlag('op');
      if (getFlag('wob')) params.targetWobKlb = Number(getFlag('wob'));
      if (getFlag('depth')) params.currentBitDepthFt = Number(getFlag('depth'));
      if (getFlag('tvd')) params.tvdFt = Number(getFlag('tvd'));
      await api('POST', '/api/v1/control', { action: 'set_well_params', params });
      break;
    }
    case 'move':
      await api('POST', '/api/v1/control', {
        action: 'move_depth',
        params: {
          deltaFt: Number(getFlag('ft', '0')),
          deltaStands: Number(getFlag('stands', '0')),
        },
      });
      break;
    case 'journal':
      await api('POST', '/api/v1/control', {
        action: 'add_journal_entry',
        params: {
          summary: getFlag('summary', 'Logged via NWD CLI'),
          category: getFlag('category', 'Drilling'),
          shift: getFlag('shift', 'Day'),
        },
      });
      break;
    case 'calc': {
      const type = args[1] || 'kill_sheet';
      const params = {};
      for (let i = 2; i < args.length; i += 2) {
        if (args[i].startsWith('--') && i + 1 < args.length) {
          const k = args[i].slice(2);
          if (k === 'url' || k === 'token') continue;
          const num = Number(args[i + 1]);
          params[k] = Number.isNaN(num) ? args[i + 1] : num;
        }
      }
      await api('POST', '/api/v1/calculate', { type, params });
      break;
    }
    default:
      console.log(`NWD Drilling CLI — Control & Audit running NWD App
Commands:
  health                                  Check running app health
  state                                   Get live rig/well/hydraulics JSON
  rigs                                    List all visible rigs and wells
  audit                                   Run 16-rule input error & anomaly audit
  optimal-spm                             Apply Smart Flow Advisor optimal SPM
  set --mw 11.4 --spm 80 --op Drilling    Update active well parameters
  move --ft 93 --stands -1                Move bit depth (+Stand / -Stand)
  journal --summary "..."                 Add shift journal entry
  calc <type> --key val                   Run API/IADC equation (kill_sheet|free_point|slug|mud_weight_up|dilution)`);
  }
} catch (err) {
  console.error('CLI Error:', err.message);
  process.exit(1);
}
