/**
 * Apex basics: List / Set / Map. Debug-only, no DML - run via
 * `ApexBasicsCollections.run();` from an anonymous Apex window.
 */
public with sharing class ApexBasicsCollections {
    public static void run() {
        runListExample();
        runSetExample();
        runMapExample();
    }

    private static void runListExample() {
        List<String> industries = new List<String>{ 'Technology', 'Manufacturing', 'Retail' };
        industries.add('Finance');
        industries.remove(0);
        System.debug('List after add/remove: ' + industries);
    }

    private static void runSetExample() {
        // Sets dedupe automatically and have no guaranteed order.
        Set<String> uniqueIndustries = new Set<String>{ 'Technology', 'Technology', 'Retail' };
        System.debug('Set size after inserting a duplicate: ' + uniqueIndustries.size());
    }

    private static void runMapExample() {
        Map<String, Integer> industryHeadcount = new Map<String, Integer>{ 'Technology' => 120, 'Retail' => 45 };
        industryHeadcount.put('Finance', 30);
        for (String industry : industryHeadcount.keySet()) {
            System.debug(industry + ' -> ' + industryHeadcount.get(industry));
        }
    }
}
