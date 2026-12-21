type Ticket = { ownerUid?: unknown; digest?: unknown; expiresAt?: unknown };

export function canRedeemEnrollment(ticket: Ticket | null | undefined,
  ownerUid: string, digest: string, now: number): boolean {
  return !!ticket && ticket.digest === digest && ticket.ownerUid === ownerUid &&
    typeof ticket.expiresAt === 'number' && Number.isFinite(ticket.expiresAt) && ticket.expiresAt > now;
}

export function pendingEnrollmentTickets(record: (Ticket & { tickets?: unknown }) | undefined, ownerUid: string, now: number): Ticket[] {
  const tickets = Array.isArray(record?.tickets) ? record.tickets : [record];
  return tickets.filter(ticket => typeof ticket?.digest === 'string' && canRedeemEnrollment(ticket, ownerUid, ticket.digest, now));
}
