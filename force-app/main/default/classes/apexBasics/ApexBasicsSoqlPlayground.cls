/**
 * Apex basics/advanced SOQL: relationship subqueries, aggregate queries,
 * and semi-joins. Debug-only, read-only (no DML) - safe to run in any org
 * that has at least a few Accounts/Contacts.
 */
public with sharing class ApexBasicsSoqlPlayground {
    public static void run() {
        runParentToChildSubquery();
        runAggregateQuery();
        runSemiJoin();
        runOnboardedThisWeek();
    }

    private static void runParentToChildSubquery() {
        for (Account acc : [SELECT Id, Name, (SELECT Id, LastName FROM Contacts) FROM Account WITH USER_MODE LIMIT 5]) {
            System.debug('Account ' + acc.Name + ' has ' + acc.Contacts.size() + ' contact(s).');
        }
    }

    private static void runAggregateQuery() {
        for (AggregateResult ar : [SELECT Industry, COUNT(Id) accountCount FROM Account WITH USER_MODE GROUP BY Industry]) {
            System.debug(ar.get('Industry') + ': ' + ar.get('accountCount'));
        }
    }

    private static void runSemiJoin() {
        List<Account> accountsWithContacts = [
            SELECT Id, Name
            FROM Account
            WHERE Id IN (SELECT AccountId FROM Contact)
            WITH USER_MODE
            LIMIT 10
        ];
        System.debug('Accounts with at least one contact: ' + accountsWithContacts.size());
    }

    private static void runOnboardedThisWeek() {
        Integer onboardedCount = [SELECT COUNT() FROM Account WHERE CreatedDate = THIS_WEEK AND Created_From_Flow__c = true WITH USER_MODE];
        System.debug('Accounts onboarded this week (via Flow): ' + onboardedCount);
    }
}
