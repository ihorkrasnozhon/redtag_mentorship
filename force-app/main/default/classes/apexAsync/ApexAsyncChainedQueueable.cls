/**
 * Chained queueable using Salesforce's own stack-depth tracking
 * (System.AsyncInfo) instead of a hand-rolled step counter. Every execution
 * asks the platform "how deep are we?" and "what's the max allowed?" before
 * deciding whether to chain another link - the depth guard any real
 * self-chaining queueable needs, so a bug can never cause an unbounded
 * chain.
 *
 * System.AsyncInfo.hasMaxStackDepth() is true by default in Developer/Trial
 * orgs (capped at 5) and false in production unless a max is explicitly set
 * via AsyncOptions on System.enqueueJob. demoMaxDepth keeps this specific
 * demo short regardless of which kind of org it runs in.
 *
 * No DML anywhere in the chain - just debug logs, so it's safe to run in
 * any org via `System.enqueueJob(new ApexAsyncChainedQueueable());`.
 *
 * executionLog is static so the test class can assert on the exact order
 * the chain ran in. That trick only works because Test.startTest()/
 * stopTest() runs the whole chain synchronously within one test transaction
 * - in real production usage each chained job is its own async transaction
 * and would NOT share this in-memory list.
 */
public with sharing class ApexAsyncChainedQueueable implements Queueable {
    @TestVisible
    private static Integer demoMaxDepth = 3;

    public static List<String> executionLog = new List<String>();

    public void execute(QueueableContext context) {
        Integer currentDepth = System.AsyncInfo.getCurrentQueueableStackDepth();
        executionLog.add('Depth ' + currentDepth + ' executed');
        System.debug('ApexAsyncChainedQueueable executing at stack depth ' + currentDepth + ' of ' + effectiveMaxDepth());

        if (currentDepth < effectiveMaxDepth()) {
            System.enqueueJob(new ApexAsyncChainedQueueable());
        } else {
            executionLog.add('Chain stopped at depth ' + currentDepth);
            System.debug('ApexAsyncChainedQueueable chain stopped - depth guard reached.');
        }
    }

    private static Integer effectiveMaxDepth() {
        if (System.AsyncInfo.hasMaxStackDepth()) {
            return Math.min(demoMaxDepth, System.AsyncInfo.getMaximumQueueableStackDepth());
        }
        return demoMaxDepth;
    }
}
