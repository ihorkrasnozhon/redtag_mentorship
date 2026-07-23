/**
 * "Batch in a batch" - the inner job. See ApexAsyncOuterBatch for why it's
 * started from finish() rather than execute(). Debug-only, no DML.
 */
public with sharing class ApexAsyncInnerBatch implements Database.Batchable<SObject> {
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator('SELECT Id, Name FROM Contact LIMIT 200');
    }

    public void execute(Database.BatchableContext bc, List<Contact> scope) {
        System.debug('ApexAsyncInnerBatch processing ' + scope.size() + ' contact(s) in this chunk.');
    }

    public void finish(Database.BatchableContext bc) {
        ApexAsyncOuterBatch.executionLog.add('Inner batch finished');
        System.debug('ApexAsyncInnerBatch finished.');
    }
}
