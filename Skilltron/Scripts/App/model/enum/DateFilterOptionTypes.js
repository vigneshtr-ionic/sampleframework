Utils.namespace("Skilltron.model");

Skilltron.model.DateFilterOptionTypes={
    TODAY:1,
    TOMORROW:2,
    YESTERDAY:3,
    THIS_WEEK:4,
    THIS_MONTH:5,
    GREATER_THAN_MONTH:6,
    GREATER_THAN_MONTH_AGO:7,
    LAST_MONTH:8,
    LAST_6_MONTHS:9,
    LAST_YEAR:10,
    GREATER_THAN_1_YEAR:11,
    NEXT_MONTH:12,
    NEXT_6_MONTHS:13,
    NEXT_YEAR:14,
    GREATER_THAN_1_YEAR_AGO:15
};
Skilltron.model.DateFilterOptionTypesNew={
    YESTERDAY:1,
    TODAY:2,
    TOMORROW:3,
    LAST_7_DAYS:4,
    LAST_30_DAYS:5,
    LAST_90_DAYS:6,
    LAST_180_DAYS:7,
    LAST_365_DAYS:8,
    GREATER_THAN_365_DAYS_AGO:9,
    NEXT_7_DAYS:10,
    NEXT_30_DAYS:11,
    NEXT_90_DAYS:12,
    NEXT_180_DAYS:13,
    NEXT_365_DAYS:14,
    GREATER_THAN_365_DAYS:15,
    PAST_DUE_DATE:-1
   
};

Skilltron.model.DateFilterOptionTypesNew.getLabel=function(dateEnum){
    var dateOptions=Skilltron.model.DateFilterOptionTypesNew;
    switch(dateEnum){
        case dateOptions.YESTERDAY:            
            return S.getLocaleText("dateFilterOption.yesterday");
        case dateOptions.TODAY:            
            return S.getLocaleText("dateFilterOption.today");
        case dateOptions.TOMORROW:            
            return S.getLocaleText("dateFilterOption.tomorrow");
        case dateOptions.LAST_7_DAYS: 
            return S.getLocaleText("dateFilterOption.last7days");
        case dateOptions.LAST_30_DAYS: 
            return S.getLocaleText("dateFilterOption.last30days");
        case dateOptions.LAST_90_DAYS: 
            return S.getLocaleText("dateFilterOption.last90days");
        case dateOptions.LAST_180_DAYS: 
            return S.getLocaleText("dateFilterOption.last180days");
        case dateOptions.LAST_365_DAYS: 
            return S.getLocaleText("dateFilterOption.last365days");
        case dateOptions.GREATER_THAN_365_DAYS_AGO: 
            return S.getLocaleText("dateFilterOption.greaterthan365days");
        case dateOptions.NEXT_7_DAYS: 
            return S.getLocaleText("dateFilterOption.next7days");
        case dateOptions.NEXT_30_DAYS: 
            return S.getLocaleText("dateFilterOption.next30days");
        case dateOptions.NEXT_90_DAYS: 
            return S.getLocaleText("dateFilterOption.next90days");
        case dateOptions.NEXT_180_DAYS: 
            return S.getLocaleText("dateFilterOption.next180days");
        case dateOptions.NEXT_365_DAYS: 
            return S.getLocaleText("dateFilterOption.next365days");
        case dateOptions.GREATER_THAN_365_DAYS: 
            return S.getLocaleText("dateFilterOption.greaterthan365days");
        case dateOptions.PAST_DUE_DATE:
            return S.getLocaleText("dateFilterOption.pastduedate");

        
    }
};