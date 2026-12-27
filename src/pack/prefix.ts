import { prefixLen } from '../bend/host';
import { isSkippedTitle } from './bucket';
import type { PrefixEntry } from './types';
export { buildLenToRegex } from './regex';
export function buildPrefixTrie(entries: readonly PrefixEntry[]): Record<string, string> {
  const prefix = new Map<string, string>();
  for (const entry of entries) {
    const title = entry.t;
    if (title.length === 0) continue;
    if (isSkippedTitle(title)) continue;
    const preLen = prefixLen(title);
    const pre = title.slice(0, preLen);
    const post = title.slice(preLen);
    if (post.length) {
      prefix.set(pre, (prefix.get(pre) || '') + '|' + post);
    } else {
      prefix.set(pre, prefix.get(pre) || '');
    }
  }
  return Object.fromEntries(prefix);
}
