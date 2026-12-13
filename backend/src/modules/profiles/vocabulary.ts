/**
 * Controlled vocabularies for sensitive fields. Using fixed values (not free text) keeps blind
 * indexes exact and lets preferences filter reliably.
 */
export const RELIGIONS = ['christianity', 'islam', 'traditional', 'other', 'none'] as const;
export type Religion = (typeof RELIGIONS)[number];

/** Nationalities are ISO 3166-1 alpha-2 codes, upper case. */
export const NATIONALITY_PATTERN = /^[A-Z]{2}$/;
