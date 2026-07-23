// Run with: SFDX: Execute Anonymous Apex with Editor Contents
// Then check debug logs (or `sf apex tail log`) for the Step 1 -> Step 2 ->
// Step 3 chain executing one after another.

System.enqueueJob(new ApexAsyncChainedQueueableStepOne());
