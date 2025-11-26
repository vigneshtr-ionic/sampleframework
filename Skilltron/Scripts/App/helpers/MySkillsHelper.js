/**
 * Returns modules by updating udfvalues and udfname only if property 'udfValues' has data
 * @param {*} udfFilterFieldIds 
 * @param {*} modules 
 * @param {*} organizationalMetaDataFields 
 * @param {*} callBack 
 */
const getModulesWithUDFFilterData = (udfFilterFieldIds=[], modules={}, organizationalMetaDataFields={}, callBack = Utils.emptyFn) => {
    if(udfFilterFieldIds?.length > 0){
        const getUDFList = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUserDefinedFieldList?fieldId={0}".format(udfFilterFieldIds)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (data) => {
                const udfFieldList = JSON.parse(data);
                const updatedModules = mapUDFDataWithModules(modules, udfFieldList, organizationalMetaDataFields);
                callBack(updatedModules)
            }
        });
        getUDFList.submitRequest();
    }
}


/**
 * Returns UDFfieldIds mapped under discoverabilityData in a module
 * @param {*} modules 
 */
const getUdfFilterIds = (modules={})=>{
    let udfFilterFieldIds = new Set();
    modules?.map(module=>{
        if(module?.discoverabilityData?.udfValues?.length>0){
            module?.discoverabilityData?.udfValues?.map(field=>{
                udfFilterFieldIds.add(field.fieldId)
            }) 
        }
    })
    return Array.from(udfFilterFieldIds)?.join();
}

/**
 * Returns Unique UDFValues mapped under discoverabilityData in a module
 * @param {*} modules 
 */
const getUdfFilterValues = (modules={})=>{
    let udfValues = []
    modules?.map(module=>{
        if(module?.discoverabilityData?.udfValues?.length>0){
            udfValues = [...udfValues, ...module?.discoverabilityData?.udfValues]
        }        
    })

    //Filtering out the duplicate udfdata common in different modules
    return Array.from(
        new Set(udfValues?.map(JSON.stringify)),
        (item) => JSON.parse(item)
      );
}


/**
 * update and return modules with udf data
 * @param {*} modules 
 * @param {*} udfFieldList 
 * @returns 
 */
const mapUDFDataWithModules = (modules={}, udfFieldList={},organizationalMetaDataFields={})=>{
    
    modules?.forEach(module=>{
        if(module?.discoverabilityData?.udfValues?.length>0){
            
            module?.discoverabilityData?.udfValues?.forEach(field=>{
                organizationalMetaDataFields?.forEach(udf=>{
                    if(udf.fieldId === field.fieldId){
                        field.fieldName = udf.fieldName
                }});                
                udfFieldList?.forEach(listItem=>{
                    if(listItem.fieldId === field.fieldId){
                        listItem.fieldListValue.forEach(item => {
                            if(item.listItemId === field.listItemId){
                                field.listItemValue = item.listItemValue
                            }
                })}})});
        }
    })

    return modules;
}

export {
    getModulesWithUDFFilterData,
    getUdfFilterIds,
    getUdfFilterValues
}