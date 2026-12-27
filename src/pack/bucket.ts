import { bucketIndex as bendBucketIndex } from '../bend/host';
import type { Lang } from './types';

export function bucketIndex(title: string, lang: Lang): number {
  return bendBucketIndex(title, lang === 'a');
}

export { filenameForTitle } from '../bend/host';
export { isSkippedTitle, FileTitleAcceptor } from './title-filter';
