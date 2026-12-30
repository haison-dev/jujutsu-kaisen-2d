// Tokens spent on this project per day by Claude Code and Codex, read from the logs on this machine.
// node tools/measure_tokens.cjs [days]
const fs = require('fs'), os = require('os'), path = require('path');
const days = Number(process.argv[2] || 7), home = os.homedir(), root = path.resolve(__dirname, '..');
const since = Date.now() - days * 864e5, rows = {};
const same = p => p && path.resolve(p).toLowerCase() === root.toLowerCase();
const files = dir => fs.existsSync(dir) ? fs.readdirSync(dir, { recursive: true }).map(f => path.join(dir, f)).filter(f => f.endsWith('.jsonl') && fs.statSync(f).mtimeMs > since) : [];
function add(tool, time, fresh, cached, output, session) {
	if (Date.parse(time) < since) return;
	const day = new Date(time).toLocaleDateString('sv');
	const row = rows[day + ' ' + tool] ??= { fresh: 0, cached: 0, output: 0, calls: 0, starts: {} };
	row.fresh += fresh; row.cached += cached; row.output += output; row.calls++;
	row.starts[session] ??= fresh + cached;
}
function lines(file, use) {
	for (const line of fs.readFileSync(file, 'utf8').split('\n')) if (line.includes('_tokens"') || line.includes('"session_meta"')) { try { use(JSON.parse(line)); } catch { } }
}
for (const file of files(path.join(home, '.claude/projects', root.replace(/[^A-Za-z0-9]/g, '-').replace(/^./, c => c.toLowerCase())))) {
	const seen = new Set(); // One reply is logged once per content block.
	lines(file, row => {
		const use = row.message?.usage;
		if (!use || seen.has(row.message.id)) return;
		seen.add(row.message.id);
		add('Claude', row.timestamp, use.input_tokens + (use.cache_creation_input_tokens || 0), use.cache_read_input_tokens || 0, use.output_tokens, file);
	});
}
for (const file of [...files(path.join(home, '.codex/sessions')), ...files(path.join(home, '.codex/archived_sessions'))]) {
	let here = false, total = -1;
	lines(file, row => {
		if (row.type === 'session_meta') here ||= same(row.payload.cwd);
		const info = row.payload?.type === 'token_count' && row.payload.info;
		if (!here || !info || info.total_token_usage.total_tokens === total) return;
		total = info.total_token_usage.total_tokens;
		const use = info.last_token_usage;
		add('Codex', row.timestamp, use.input_tokens - use.cached_input_tokens, use.cached_input_tokens, use.output_tokens, file);
	});
}
const k = n => Math.round(n / 1000).toLocaleString('vi') + 'k';
console.log('Ngày       Công cụ | lượt gọi | phiên | mở phiên (giữa) | đọc mới | đọc lại từ cache | viết ra');
for (const key of Object.keys(rows).sort()) {
	const row = rows[key], starts = Object.values(row.starts).sort((a, b) => a - b);
	console.log(`${key.padEnd(18)} | ${row.calls} | ${starts.length} | ${k(starts[starts.length >> 1])} | ${k(row.fresh)} | ${k(row.cached)} | ${k(row.output)}`);
}
