#!/usr/bin/env node
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');

function loadPlaywright() {
  const searchPaths = [
    __dirname,
    path.join(os.homedir(), 'remote-browser'),
    path.join(os.homedir(), 'familysearch-helper'),
  ];
  for (const base of searchPaths) {
    try {
      const resolved = require.resolve('playwright-core', { paths: [base] });
      return require(resolved);
    } catch {
      // try next path
    }
  }
  console.error(
    'ERROR: playwright-core not found. Install it in ~/remote-browser (npm init -y && npm i playwright-core).'
  );
  process.exit(1);
}

function parseArgs(argv) {
  const positional = [];
  const flags = {};
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a.startsWith('--')) {
      const key = a.slice(2);
      const next = argv[i + 1];
      if (!next || next.startsWith('--')) {
        flags[key] = true;
      } else {
        flags[key] = next;
        i++;
      }
    } else {
      positional.push(a);
    }
  }
  return { positional, flags };
}

function getAllPages(browser) {
  const pages = [];
  for (const ctx of browser.contexts()) {
    for (const p of ctx.pages()) {
      pages.push(p);
    }
  }
  return pages;
}

async function main() {
  const { positional, flags } = parseArgs(process.argv.slice(2));
  const cmd = positional[0];
  if (!cmd || cmd === 'help' || flags.help) {
    console.log(
      [
        'Usage: remote-browser cdp <command> [args] [--cdp-port 9223] [--tab 0]',
        'Commands:',
        '  tabs                                       List open browser tabs',
        '  goto <url> [--new] [--wait domcontentloaded] Navigate or open URL',
        '  text [--selector css] [--max-chars 8000]   Extract visible text',
        '  html [--selector css] [--max-chars 16000]  Extract HTML',
        '  screenshot [out.png] [--full-page]         Capture PNG screenshot',
        '  eval <js-expression>                       Evaluate JS and print JSON',
        '  click <selector>                           Click matching element',
        '  download <url> <out-path>                  Download URL with browser session',
      ].join('\n')
    );
    process.exit(0);
  }

  const cdpPort = flags['cdp-port'] || '9223';
  const cdpUrl =
    flags['cdp-url'] || process.env.REMOTE_BROWSER_CDP_URL || `http://127.0.0.1:${cdpPort}`;

  const { chromium } = loadPlaywright();
  const browser = await chromium.connectOverCDP(cdpUrl);

  try {
    const pages = getAllPages(browser);
    const tabIdx = Number(flags.tab ?? 0);

    const pickPage = async () => {
      if (pages.length === 0) {
        const ctx = browser.contexts()[0] || (await browser.newContext());
        return await ctx.newPage();
      }
      if (tabIdx < 0 || tabIdx >= pages.length) {
        throw new Error(`Tab index ${tabIdx} out of range (0..${pages.length - 1})`);
      }
      return pages[tabIdx];
    };

    if (cmd === 'tabs') {
      const list = [];
      for (let i = 0; i < pages.length; i++) {
        let title = '';
        try {
          title = await pages[i].title();
        } catch {
          title = '(unavailable)';
        }
        list.push({ index: i, title, url: pages[i].url() });
      }
      console.log(JSON.stringify(list, null, 2));
      return;
    }

    if (cmd === 'goto') {
      const url = positional[1];
      if (!url) throw new Error('Missing URL for goto');
      let page;
      if (flags.new) {
        const ctx = browser.contexts()[0] || (await browser.newContext());
        page = await ctx.newPage();
      } else {
        page = await pickPage();
      }
      const waitUntil = flags.wait || 'domcontentloaded';
      await page.goto(url, { waitUntil, timeout: Number(flags.timeout || 30000) });
      console.log(JSON.stringify({ ok: true, url: page.url(), title: await page.title() }));
      return;
    }

    if (cmd === 'text') {
      const page = await pickPage();
      const maxChars = Number(flags['max-chars'] || 8000);
      const text = flags.selector
        ? await page.locator(flags.selector).first().innerText({ timeout: 15000 })
        : await page.evaluate(() => document.body ? document.body.innerText : '');
      const trimmed = text.length > maxChars ? `${text.slice(0, maxChars)}\n...[truncated ${text.length - maxChars} chars]` : text;
      console.log(trimmed);
      return;
    }

    if (cmd === 'html') {
      const page = await pickPage();
      const maxChars = Number(flags['max-chars'] || 16000);
      const html = flags.selector
        ? await page.locator(flags.selector).first().innerHTML({ timeout: 15000 })
        : await page.content();
      const trimmed = html.length > maxChars ? `${html.slice(0, maxChars)}\n...[truncated ${html.length - maxChars} chars]` : html;
      console.log(trimmed);
      return;
    }

    if (cmd === 'screenshot') {
      const page = await pickPage();
      const outPath = positional[1] || '/tmp/remote-browser-shot.png';
      fs.mkdirSync(path.dirname(path.resolve(outPath)), { recursive: true });
      await page.screenshot({ path: outPath, fullPage: Boolean(flags['full-page']) });
      console.log(JSON.stringify({ ok: true, path: path.resolve(outPath), url: page.url() }));
      return;
    }

    if (cmd === 'eval') {
      const expr = positional.slice(1).join(' ');
      if (!expr) throw new Error('Missing JS expression for eval');
      const page = await pickPage();
      const result = await page.evaluate((code) => {
        // eslint-disable-next-line no-eval
        return eval(code);
      }, expr);
      console.log(JSON.stringify(result, null, 2));
      return;
    }

    if (cmd === 'click') {
      const selector = positional[1];
      if (!selector) throw new Error('Missing selector for click');
      const page = await pickPage();
      await page.locator(selector).first().click({ timeout: 15000 });
      console.log(JSON.stringify({ ok: true, clicked: selector, url: page.url() }));
      return;
    }

    if (cmd === 'download') {
      const url = positional[1];
      const outPath = positional[2];
      if (!url || !outPath) throw new Error('Usage: download <url> <out-path>');
      const page = await pickPage();
      const resp = await page.request.get(url, { timeout: 60000 });
      if (!resp.ok()) {
        throw new Error(`HTTP ${resp.status()} downloading ${url}`);
      }
      const buf = await resp.body();
      fs.mkdirSync(path.dirname(path.resolve(outPath)), { recursive: true });
      fs.writeFileSync(outPath, buf);
      console.log(JSON.stringify({ ok: true, bytes: buf.length, path: path.resolve(outPath) }));
      return;
    }

    throw new Error(`Unknown cdp subcommand: ${cmd}`);
  } finally {
    await browser.close();
  }
}

main().catch((err) => {
  console.error(`ERROR: ${err.message}`);
  process.exit(1);
});
