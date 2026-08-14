public class SendEscalatedCasesFlowAction {

    @InvocableMethod(
        label='Run Send Escalated Cases Batch' 
        category='Case'
    )
    public static void runBatch() {
        Database.executeBatch(new SendEscalatedCasesBatch(), 50);
    }
}