# SSIS Derived Column: TRIM + blank to NULL

Used in the clean step on all 42 staging columns (Replace column, DT_STR 500, code page 1252).

## Pattern
```
TRIM([Col]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([Col])
```
- TRIM removes leading/trailing spaces.
- `== ""` checks whether anything is left.
- `? :` is IF / THEN / ELSE.
- NULL(DT_STR,500,1252) returns a typed NULL when the value is empty.
- SSIS only allows DT_STR in ? : if each branch is an input column or an explicit cast, so both branches are wrapped in (DT_STR,500,1252). Without the casts SSIS raises error 0xC00470ED.

Check after the load: SELECT COUNT(*) FROM <table> WHERE BankName = '' should return 0.

## All 42 expressions
```
AsOfDate:  TRIM([AsOfDate]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([AsOfDate])
Program:  TRIM([Program]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([Program])
LocationID:  TRIM([LocationID]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([LocationID])
BorrName:  TRIM([BorrName]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BorrName])
BorrStreet:  TRIM([BorrStreet]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BorrStreet])
BorrCity:  TRIM([BorrCity]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BorrCity])
BorrState:  TRIM([BorrState]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BorrState])
BorrZip:  TRIM([BorrZip]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BorrZip])
BankName:  TRIM([BankName]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankName])
BankFDICNumber:  TRIM([BankFDICNumber]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankFDICNumber])
BankNCUANumber:  TRIM([BankNCUANumber]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankNCUANumber])
BankStreet:  TRIM([BankStreet]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankStreet])
BankCity:  TRIM([BankCity]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankCity])
BankState:  TRIM([BankState]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankState])
BankZip:  TRIM([BankZip]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BankZip])
GrossApproval:  TRIM([GrossApproval]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([GrossApproval])
SBAGuaranteedApproval:  TRIM([SBAGuaranteedApproval]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([SBAGuaranteedApproval])
ApprovalDate:  TRIM([ApprovalDate]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([ApprovalDate])
ApprovalFY:  TRIM([ApprovalFY]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([ApprovalFY])
FirstDisbursementDate:  TRIM([FirstDisbursementDate]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([FirstDisbursementDate])
ProcessingMethod:  TRIM([ProcessingMethod]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([ProcessingMethod])
InitialInterestRate:  TRIM([InitialInterestRate]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([InitialInterestRate])
FixedorVariableInterestInd:  TRIM([FixedorVariableInterestInd]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([FixedorVariableInterestInd])
TermInMonths:  TRIM([TermInMonths]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([TermInMonths])
NaicsCode:  TRIM([NaicsCode]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([NaicsCode])
NaicsDescription:  TRIM([NaicsDescription]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([NaicsDescription])
FranchiseCode:  TRIM([FranchiseCode]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([FranchiseCode])
FranchiseName:  TRIM([FranchiseName]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([FranchiseName])
ProjectCounty:  TRIM([ProjectCounty]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([ProjectCounty])
ProjectState:  TRIM([ProjectState]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([ProjectState])
SBADistrictOffice:  TRIM([SBADistrictOffice]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([SBADistrictOffice])
CongressionalDistrict:  TRIM([CongressionalDistrict]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([CongressionalDistrict])
BusinessType:  TRIM([BusinessType]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BusinessType])
BusinessAge:  TRIM([BusinessAge]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([BusinessAge])
LoanStatus:  TRIM([LoanStatus]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([LoanStatus])
PaidInFullDate:  TRIM([PaidInFullDate]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([PaidInFullDate])
ChargeOffDate:  TRIM([ChargeOffDate]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([ChargeOffDate])
GrossChargeOffAmount:  TRIM([GrossChargeOffAmount]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([GrossChargeOffAmount])
RevolverStatus:  TRIM([RevolverStatus]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([RevolverStatus])
JobsSupported:  TRIM([JobsSupported]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([JobsSupported])
CollateralInd:  TRIM([CollateralInd]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([CollateralInd])
SoldSecMrktInd:  TRIM([SoldSecMrktInd]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([SoldSecMrktInd])
```
