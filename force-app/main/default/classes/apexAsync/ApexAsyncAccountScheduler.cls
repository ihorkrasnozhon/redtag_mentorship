/**
 * Schedulable entry point that kicks off the ApexAsyncOuterBatch -> ApexAsyncInnerBatch
 * chain. Schedule it ad hoc from anonymous Apex, e.g.:
 *   System.schedule('Nightly Account Batch', '0 0 2 * * ?', new ApexAsyncAccountScheduler());
 */
public with sharing class ApexAsyncAccountScheduler implements Schedulable {
    public void execute(SchedulableContext sc) {
        System.debug('ApexAsyncAccountScheduler firing. Starting ApexAsyncOuterBatch...');
        Database.executeBatch(new ApexAsyncOuterBatch());
    }
}
