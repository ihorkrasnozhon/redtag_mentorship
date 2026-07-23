/**
 * Apex controller backing the LWC parent/child + pub-sub demos.
 * Prefixed "Lwc" (not "ApexBasics"/"ApexAsync") so it groups with the LWC topic when searching.
 */
public with sharing class LwcAccountController {
    @AuraEnabled(cacheable = true)
    public static List<Account> getAccounts() {
        return [
            SELECT Id, Name, Industry, AnnualRevenue
            FROM Account
            WITH USER_MODE
            ORDER BY Name
            LIMIT 50
        ];
    }

    // The one place in this demo that performs real DML - you can't demo "editing
    // an Account refreshes a datatable elsewhere" without an actual edit.
    @AuraEnabled
    public static void updateAccountName(Id accountId, String newName) {
        if (String.isBlank(newName)) {
            throw new AuraHandledException('Account name cannot be blank.');
        }
        Account acc = new Account(Id = accountId, Name = newName);
        update as user acc;
    }
}
