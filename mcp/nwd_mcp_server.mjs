#!/usr/bin/env node
/**
 * NWD Drilling Operations Suite — Zero-Dependency MCP (Model Context Protocol) Stdio Bridge.
 * Connects any MCP client (Antigravity, Claude Desktop, Cursor, Windsurf) to the running
 * NWD Drilling App's embedded `/mcp` JSON-RPC 2.0 endpoint.
 *
 * Environment variables:
 *   NWD_API_URL   (default: http://127.0.0.1:8765)
 *   NWD_API_TOKEN (Bearer token shown in NWD App -> AI & Agents -> API / CLI / MCP)
 */
import readline from 'node:readline';

const BASE_URL = (process.env.NWD_API_URL || 'http://127.0.0.1:8765').replace(/\/$/, '');
const TOKEN = process.env.NWD_API_TOKEN || '';

const rl = readline.createInterface({ input: process.stdin, terminal: false });

rl.on('line', async (line) => {
  const trimmed = line.trim();
  if (!trimmed) return;
  let req;
  try {
    req = JSON.parse(trimmed);
  } catch {
    return;
  }

  // Notifications without an id do not expect a response
  if (req.id === undefined || req.id === null) {
    return;
  }

  try {
    const resp = await fetch(`${BASE_URL}/mcp`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        ...(TOKEN ? { Authorization: `Bearer ${TOKEN}` } : {}),
      },
      body: JSON.stringify(req),
    });
    const text = await resp.text();
    if (!resp.ok) {
      process.stdout.write(
        JSON.stringify({
          jsonrpc: '2.0',
          id: req.id,
          error: { code: -32000, message: `NWD HTTP ${resp.status}: ${text}` },
        }) + '\n',
      );
      return;
    }
    process.stdout.write(text.trim() + '\n');
  } catch (err) {
    process.stdout.write(
      JSON.stringify({
        jsonrpc: '2.0',
        id: req.id,
        error: {
          code: -32001,
          message: `Cannot reach NWD App at ${BASE_URL}/mcp (is the Control Server running?): ${err.message}`,
        },
      }) + '\n',
    );
  }
});
