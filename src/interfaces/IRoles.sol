// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.24;

interface IRoles {
    error NotAuthorized();
    error NotKyc();
    error TransfersPaused();
    error NavStale();
    error InvalidProof();
    error RedemptionsPaused();
    error IssuancePaused();
}
