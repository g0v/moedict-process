import { kernel, stringOf, unitsOf } from './host';

export function reverseXrefId(heteronymId: string): string {
  return stringOf(kernel.reverse_xref_id(unitsOf(heteronymId)));
}

export function reverseXrefWord(mandarin: string): string {
  return stringOf(kernel.reverse_xref_word(unitsOf(mandarin)));
}
