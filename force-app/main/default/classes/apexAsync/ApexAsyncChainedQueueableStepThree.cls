/**
 * Chained queueables: Step 3 of 3 - end of the chain. See
 * ApexAsyncChainedQueueableStepOne for the full chain explanation.
 */
public with sharing class ApexAsyncChainedQueueableStepThree implements Queueable {
    public void execute(QueueableContext context) {
        ApexAsyncChainedQueueableStepOne.executionLog.add('Step 3 executed - chain complete');
        System.debug('ApexAsyncChainedQueueableStepThree executing. Chain complete.');
    }
}
