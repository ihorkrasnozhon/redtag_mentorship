/**
 * "Batch in a batch": ApexAsyncOuterBatch processes Accounts, then its
 * finish() kicks off ApexAsyncInnerBatch to process Contacts. Debug-only,
 * no DML in either batch.
 *
 * The nested Database.executeBatch() call is deliberately placed in
 * finish(), not execute(). Calling it from execute() would try to start a
 * new batch job once per chunk of the outer batch's scope, and a single
 * transaction can only have 5 batch jobs queued/active at once - for any
 * outer batch with more than a handful of chunks that blows the limit.
 * finish() runs exactly once, after all chunks are done, so it's the safe
 * place to chain to another batch job.
 */
public with sharing class ApexAsyncOuterBatch implements Database.Batchable<SObject> {
    // Shared with ApexAsyncInnerBatch so tests can assert both batches ran
    // without querying the org-wide AsyncApexJob table (which isn't reliably
    // scoped to a single test method when other tests also start these
    // classes in the same run).
    public static List<String> executionLog = new List<String>();

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator('SELECT Id, Name FROM Account LIMIT 200');
    }

    public void execute(Database.BatchableContext bc, List<Account> scope) {
        System.debug('ApexAsyncOuterBatch processing ' + scope.size() + ' account(s) in this chunk.');
    }

    public void finish(Database.BatchableContext bc) {
        executionLog.add('Outer batch finished');
        System.debug('ApexAsyncOuterBatch finished. Starting ApexAsyncInnerBatch...');
        Database.executeBatch(new ApexAsyncInnerBatch());
    }
}
