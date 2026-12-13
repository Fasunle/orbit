import { createHmac, timingSafeEqual } from 'node:crypto';

import { Injectable } from '@nestjs/common';

export interface PaystackInitResult {
  authorizationUrl: string;
  reference: string;
}

export interface PaystackTransaction {
  reference: string;
  status: 'success' | 'failed' | 'abandoned' | 'pending';
  amountKobo: number;
  currency: string;
  metadata: Record<string, unknown>;
}

export interface ResolvedAccount {
  accountName: string;
  accountNumber: string;
}

/** Paystack web payments, account resolution and transfers. Chosen by `PAYSTACK_PROVIDER`. */
export abstract class PaystackProvider {
  abstract initializeTransaction(input: {
    email: string;
    amountKobo: number;
    reference: string;
    metadata: Record<string, unknown>;
    callbackUrl?: string;
  }): Promise<PaystackInitResult>;
  abstract verifyTransaction(reference: string): Promise<PaystackTransaction>;
  abstract resolveAccount(accountNumber: string, bankCode: string): Promise<ResolvedAccount>;
  abstract createTransferRecipient(input: {
    name: string;
    accountNumber: string;
    bankCode: string;
  }): Promise<string>;
  abstract initiateTransfer(input: {
    amountKobo: number;
    recipientCode: string;
    reference: string;
  }): Promise<string>;
  /** Checks the `x-paystack-signature` header (HMAC SHA-512 of the raw body with the secret key). */
  abstract verifyWebhookSignature(rawBody: Buffer, signature: string | undefined): boolean;
}

export function paystackSignatureValid(
  secret: string,
  rawBody: Buffer,
  signature: string | undefined,
): boolean {
  if (!signature) return false;
  const expected = createHmac('sha512', secret).update(rawBody).digest();
  const given = Buffer.from(signature, 'hex');
  return given.length === expected.length && timingSafeEqual(given, expected);
}

@Injectable()
export class FakePaystackProvider extends PaystackProvider {
  static readonly SECRET = 'fake-paystack-secret';
  readonly transactions = new Map<string, PaystackTransaction>();

  initializeTransaction(input: {
    amountKobo: number;
    reference: string;
    metadata: Record<string, unknown>;
  }): Promise<PaystackInitResult> {
    this.transactions.set(input.reference, {
      reference: input.reference,
      status: 'success',
      amountKobo: input.amountKobo,
      currency: 'NGN',
      metadata: input.metadata,
    });
    return Promise.resolve({
      authorizationUrl: `https://checkout.fake/${input.reference}`,
      reference: input.reference,
    });
  }

  verifyTransaction(reference: string): Promise<PaystackTransaction> {
    const tx = this.transactions.get(reference);
    return tx ? Promise.resolve(tx) : Promise.reject(new Error(`Unknown reference ${reference}`));
  }

  resolveAccount(accountNumber: string): Promise<ResolvedAccount> {
    return Promise.resolve({ accountName: 'ADA OBI', accountNumber });
  }

  createTransferRecipient(): Promise<string> {
    return Promise.resolve(`RCP_fake_${Date.now()}`);
  }

  initiateTransfer(input: { reference: string }): Promise<string> {
    return Promise.resolve(`TRF_fake_${input.reference}`);
  }

  verifyWebhookSignature(rawBody: Buffer, signature: string | undefined): boolean {
    return paystackSignatureValid(FakePaystackProvider.SECRET, rawBody, signature);
  }
}
