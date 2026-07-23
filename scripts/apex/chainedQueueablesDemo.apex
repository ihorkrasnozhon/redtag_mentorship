// Run with: SFDX: Execute Anonymous Apex with Editor Contents
// Then check debug logs (or `sf apex tail log`) for the chain executing
// one link after another, using System.AsyncInfo.getCurrentQueueableStackDepth()
// to decide when to stop instead of a hand-rolled counter.

System.enqueueJob(new ApexAsyncChainedQueueable());
