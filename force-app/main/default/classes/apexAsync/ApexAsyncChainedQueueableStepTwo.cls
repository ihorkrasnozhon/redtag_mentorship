/**
 * Chained queueables: Step 2 of 3. See ApexAsyncChainedQueueableStepOne for
 * the full chain explanation.
 */
public with sharing class ApexAsyncChainedQueueableStepTwo implements Queueable {
    public void execute(QueueableContext context) {
        ApexAsyncChainedQueueableStepOne.executionLog.add('Step 2 executed');
        System.debug('ApexAsyncChainedQueueableStepTwo executing. Enqueueing step 3...');
        System.enqueueJob(new ApexAsyncChainedQueueableStepThree());
    }
}
