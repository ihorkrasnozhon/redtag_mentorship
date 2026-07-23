/**
 * Chained queueables: Step 1 of 3. Each step enqueues the next from inside
 * execute(). No DML anywhere in this chain - just debug logs, so it's safe
 * to run in any org via `System.enqueueJob(new ApexAsyncChainedQueueableStepOne());`.
 *
 * executionLog is static so the test class can assert on the exact order the
 * chain ran in. That trick only works because Test.startTest()/stopTest()
 * runs the whole chain synchronously within one test transaction - in real
 * production usage each chained job is its own async transaction and would
 * NOT share this in-memory list.
 */
public with sharing class ApexAsyncChainedQueueableStepOne implements Queueable {
    public static List<String> executionLog = new List<String>();

    public void execute(QueueableContext context) {
        executionLog.add('Step 1 executed');
        System.debug('ApexAsyncChainedQueueableStepOne executing. Enqueueing step 2...');
        System.enqueueJob(new ApexAsyncChainedQueueableStepTwo());
    }
}
