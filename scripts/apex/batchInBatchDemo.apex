// Run with: SFDX: Execute Anonymous Apex with Editor Contents
// Watch Setup > Apex Jobs, or debug logs, for ApexAsyncOuterBatch running
// first, then its finish() starting ApexAsyncInnerBatch.

Database.executeBatch(new ApexAsyncOuterBatch());
