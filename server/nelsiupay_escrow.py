#!/usr/bin/env python3
"""
NelsiusPay (+237 Mobile Money / Orange Money) & Lobby Escrow Engine.
Gated behind compliance/live flag (`enabled=False` by default) so virtual
competitions run safely while real-money wagering awaits explicit activation.
"""

from __future__ import annotations

import hashlib
import hmac
import re
from dataclasses import dataclass, field
from typing import Dict, List, Tuple


_CM_PHONE_RE = re.compile(r"^(?:\+?237)?(6\d{8})$")


def normalize_cm_phone(raw: str) -> str:
    cleaned = re.sub(r"[\s\-().]", "", raw or "")
    m = _CM_PHONE_RE.match(cleaned)
    if not m:
        raise ValueError("Numéro Cameroun +237 invalide (format attendu : 6XXXXXXXX)")
    return "+237" + m.group(1)


def verify_webhook_signature(raw_body: bytes, signature_header: str, webhook_secret: str) -> bool:
    if not webhook_secret or not signature_header:
        return False
    expected = hmac.new(webhook_secret.encode("utf-8"), raw_body, hashlib.sha256).hexdigest()
    provided = signature_header.strip().lower()
    if provided.startswith("sha256="):
        provided = provided[7:]
    return hmac.compare_digest(expected, provided)


@dataclass
class EscrowLobby:
    room_code: str
    stake_fcfa: int
    commission_pct: float = 5.0
    status: str = "OPEN"  # OPEN, LOCKED, SETTLED, REFUNDED
    deposits: Dict[int, int] = field(default_factory=dict)  # user_id -> amount_fcfa

    def record_deposit(self, user_id: int, amount_fcfa: int) -> None:
        if self.status != "OPEN":
            raise RuntimeError("Le salon n'accepte plus de dépôts.")
        if amount_fcfa < self.stake_fcfa:
            raise ValueError(f"Mise insuffisante ({amount_fcfa} < {self.stake_fcfa} FCFA).")
        self.deposits[user_id] = amount_fcfa

    def can_start(self, expected_player_ids: List[int]) -> bool:
        if self.status != "OPEN" or len(expected_player_ids) < 2:
            return False
        return all(self.deposits.get(uid, 0) >= self.stake_fcfa for uid in expected_player_ids)

    def lock_for_race(self, expected_player_ids: List[int]) -> None:
        if not self.can_start(expected_player_ids):
            raise RuntimeError("Tous les joueurs n'ont pas encore validé leur dépôt.")
        self.status = "LOCKED"

    def settle_winner(self, winner_user_id: int) -> Tuple[int, int]:
        """Returns (winner_payout_fcfa, platform_commission_fcfa)."""
        if self.status != "LOCKED":
            raise RuntimeError("Le séquestre doit être verrouillé avant distribution.")
        if winner_user_id not in self.deposits:
            raise ValueError("Vainqueur inconnu dans ce salon.")
        pot = sum(self.deposits.values())
        commission = int(round(pot * (self.commission_pct / 100.0)))
        payout = max(0, pot - commission)
        self.status = "SETTLED"
        return payout, commission

    def refund_all(self) -> Dict[int, int]:
        if self.status == "SETTLED":
            raise RuntimeError("Impossible de rembourser un salon déjà distribué.")
        refunds = dict(self.deposits)
        self.deposits.clear()
        self.status = "REFUNDED"
        return refunds
