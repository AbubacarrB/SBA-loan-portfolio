# Right-sized Derived Column expressions (26 Nov)

Lengths from MAX(LEN) profiling on stg.Loan7a plus headroom. Set the Length field to the same number.

| Column | Max found | New length |
|---|---|---|
| AsOfDate | 10 | 10 |
| Program | 3 | 5 |
| LocationID | 7 | 10 |
| BorrName | 230 | 255 |
| BorrStreet | 80 | 100 |
| BorrCity | 40 | 50 |
| BorrState | 2 | 2 |
| BorrZip | 5 | 10 |
| BankName | 75 | 100 |
| BankFDICNumber | 5 | 10 |
| BankNCUANumber | 5 | 10 |
| BankStreet | 50 | 100 |
| BankCity | 22 | 50 |
| BankState | 2 | 2 |
| BankZip | 5 | 10 |
| GrossApproval | 9 | 20 |
| SBAGuaranteedApproval | 11 | 20 |
| ApprovalDate | 10 | 10 |
| ApprovalFY | 4 | 4 |
| FirstDisbursementDate | 10 | 10 |
| ProcessingMethod | 39 | 50 |
| InitialInterestRate | 8 | 10 |
| FixedorVariableInterestInd | 1 | 1 |
| TermInMonths | 5 | 5 |
| NaicsCode | 6 | 6 |
| NaicsDescription | 118 | 150 |
| FranchiseCode | 5 | 10 |
| FranchiseName | 184 | 200 |
| ProjectCounty | 21 | 50 |
| ProjectState | 2 | 2 |
| SBADistrictOffice | 39 | 50 |
| CongressionalDistrict | 2 | 5 |
| BusinessType | 11 | 20 |
| BusinessAge | 38 | 50 |
| LoanStatus | 6 | 10 |
| PaidInFullDate | 10 | 10 |
| ChargeOffDate | 10 | 10 |
| GrossChargeOffAmount | 10 | 20 |
| RevolverStatus | 1 | 1 |
| JobsSupported | 5 | 10 |
| CollateralInd | 1 | 1 |
| SoldSecMrktInd | 1 | 1 |

## Expressions
```
AsOfDate (Length 10):  TRIM([AsOfDate]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([AsOfDate])
Program (Length 5):  TRIM([Program]) == "" ? (DT_STR,5,1252)NULL(DT_STR,5,1252) : (DT_STR,5,1252)TRIM([Program])
LocationID (Length 10):  TRIM([LocationID]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([LocationID])
BorrName (Length 255):  TRIM([BorrName]) == "" ? (DT_STR,255,1252)NULL(DT_STR,255,1252) : (DT_STR,255,1252)TRIM([BorrName])
BorrStreet (Length 100):  TRIM([BorrStreet]) == "" ? (DT_STR,100,1252)NULL(DT_STR,100,1252) : (DT_STR,100,1252)TRIM([BorrStreet])
BorrCity (Length 50):  TRIM([BorrCity]) == "" ? (DT_STR,50,1252)NULL(DT_STR,50,1252) : (DT_STR,50,1252)TRIM([BorrCity])
BorrState (Length 2):  TRIM([BorrState]) == "" ? (DT_STR,2,1252)NULL(DT_STR,2,1252) : (DT_STR,2,1252)TRIM([BorrState])
BorrZip (Length 10):  TRIM([BorrZip]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([BorrZip])
BankName (Length 100):  TRIM([BankName]) == "" ? (DT_STR,100,1252)NULL(DT_STR,100,1252) : (DT_STR,100,1252)TRIM([BankName])
BankFDICNumber (Length 10):  TRIM([BankFDICNumber]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([BankFDICNumber])
BankNCUANumber (Length 10):  TRIM([BankNCUANumber]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([BankNCUANumber])
BankStreet (Length 100):  TRIM([BankStreet]) == "" ? (DT_STR,100,1252)NULL(DT_STR,100,1252) : (DT_STR,100,1252)TRIM([BankStreet])
BankCity (Length 50):  TRIM([BankCity]) == "" ? (DT_STR,50,1252)NULL(DT_STR,50,1252) : (DT_STR,50,1252)TRIM([BankCity])
BankState (Length 2):  TRIM([BankState]) == "" ? (DT_STR,2,1252)NULL(DT_STR,2,1252) : (DT_STR,2,1252)TRIM([BankState])
BankZip (Length 10):  TRIM([BankZip]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([BankZip])
GrossApproval (Length 20):  TRIM([GrossApproval]) == "" ? (DT_STR,20,1252)NULL(DT_STR,20,1252) : (DT_STR,20,1252)TRIM([GrossApproval])
SBAGuaranteedApproval (Length 20):  TRIM([SBAGuaranteedApproval]) == "" ? (DT_STR,20,1252)NULL(DT_STR,20,1252) : (DT_STR,20,1252)TRIM([SBAGuaranteedApproval])
ApprovalDate (Length 10):  TRIM([ApprovalDate]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([ApprovalDate])
ApprovalFY (Length 4):  TRIM([ApprovalFY]) == "" ? (DT_STR,4,1252)NULL(DT_STR,4,1252) : (DT_STR,4,1252)TRIM([ApprovalFY])
FirstDisbursementDate (Length 10):  TRIM([FirstDisbursementDate]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([FirstDisbursementDate])
ProcessingMethod (Length 50):  TRIM([ProcessingMethod]) == "" ? (DT_STR,50,1252)NULL(DT_STR,50,1252) : (DT_STR,50,1252)TRIM([ProcessingMethod])
InitialInterestRate (Length 10):  TRIM([InitialInterestRate]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([InitialInterestRate])
FixedorVariableInterestInd (Length 1):  TRIM([FixedorVariableInterestInd]) == "" ? (DT_STR,1,1252)NULL(DT_STR,1,1252) : (DT_STR,1,1252)TRIM([FixedorVariableInterestInd])
TermInMonths (Length 5):  TRIM([TermInMonths]) == "" ? (DT_STR,5,1252)NULL(DT_STR,5,1252) : (DT_STR,5,1252)TRIM([TermInMonths])
NaicsCode (Length 6):  TRIM([NaicsCode]) == "" ? (DT_STR,6,1252)NULL(DT_STR,6,1252) : (DT_STR,6,1252)TRIM([NaicsCode])
NaicsDescription (Length 150):  TRIM([NaicsDescription]) == "" ? (DT_STR,150,1252)NULL(DT_STR,150,1252) : (DT_STR,150,1252)TRIM([NaicsDescription])
FranchiseCode (Length 10):  TRIM([FranchiseCode]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([FranchiseCode])
FranchiseName (Length 200):  TRIM([FranchiseName]) == "" ? (DT_STR,200,1252)NULL(DT_STR,200,1252) : (DT_STR,200,1252)TRIM([FranchiseName])
ProjectCounty (Length 50):  TRIM([ProjectCounty]) == "" ? (DT_STR,50,1252)NULL(DT_STR,50,1252) : (DT_STR,50,1252)TRIM([ProjectCounty])
ProjectState (Length 2):  TRIM([ProjectState]) == "" ? (DT_STR,2,1252)NULL(DT_STR,2,1252) : (DT_STR,2,1252)TRIM([ProjectState])
SBADistrictOffice (Length 50):  TRIM([SBADistrictOffice]) == "" ? (DT_STR,50,1252)NULL(DT_STR,50,1252) : (DT_STR,50,1252)TRIM([SBADistrictOffice])
CongressionalDistrict (Length 5):  TRIM([CongressionalDistrict]) == "" ? (DT_STR,5,1252)NULL(DT_STR,5,1252) : (DT_STR,5,1252)TRIM([CongressionalDistrict])
BusinessType (Length 20):  TRIM([BusinessType]) == "" ? (DT_STR,20,1252)NULL(DT_STR,20,1252) : (DT_STR,20,1252)TRIM([BusinessType])
BusinessAge (Length 50):  TRIM([BusinessAge]) == "" ? (DT_STR,50,1252)NULL(DT_STR,50,1252) : (DT_STR,50,1252)TRIM([BusinessAge])
LoanStatus (Length 10):  TRIM([LoanStatus]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([LoanStatus])
PaidInFullDate (Length 10):  TRIM([PaidInFullDate]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([PaidInFullDate])
ChargeOffDate (Length 10):  TRIM([ChargeOffDate]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([ChargeOffDate])
GrossChargeOffAmount (Length 20):  TRIM([GrossChargeOffAmount]) == "" ? (DT_STR,20,1252)NULL(DT_STR,20,1252) : (DT_STR,20,1252)TRIM([GrossChargeOffAmount])
RevolverStatus (Length 1):  TRIM([RevolverStatus]) == "" ? (DT_STR,1,1252)NULL(DT_STR,1,1252) : (DT_STR,1,1252)TRIM([RevolverStatus])
JobsSupported (Length 10):  TRIM([JobsSupported]) == "" ? (DT_STR,10,1252)NULL(DT_STR,10,1252) : (DT_STR,10,1252)TRIM([JobsSupported])
CollateralInd (Length 1):  TRIM([CollateralInd]) == "" ? (DT_STR,1,1252)NULL(DT_STR,1,1252) : (DT_STR,1,1252)TRIM([CollateralInd])
SoldSecMrktInd (Length 1):  TRIM([SoldSecMrktInd]) == "" ? (DT_STR,1,1252)NULL(DT_STR,1,1252) : (DT_STR,1,1252)TRIM([SoldSecMrktInd])
```
