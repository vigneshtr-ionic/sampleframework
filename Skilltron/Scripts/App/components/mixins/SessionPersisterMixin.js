Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.SessionPersisterMixin={
    getSessionInitialState:function(){
        if(this.isConsumerImplementingSession()){
            var initialStateObject={};
            var sessionStateVariableMap=this.getSessionStateVariableMap();
            var widgetId=Object.keys(sessionStateVariableMap)[0];
            var variableNames=this.getStateVariableNames();
            variableNames.forEach(function(variable){
                var mappedObject=sessionStateVariableMap[widgetId][variable];
                initialStateObject[variable]=this.getValueFromDataCache(mappedObject.initialValue,widgetId,variable);
            },this);
        }
        return initialStateObject;
    },
    componentDidUpdate: function (prevProps,prevState) {
        //This method will handle change in state and update the filter and sorts on cache.
        var sessionStateVariableMap=this.getSessionStateVariableMap();
        var widgetId=Object.keys(sessionStateVariableMap)[0];
        var deeplyNestedVariables=this.getDeepNestedVariables(sessionStateVariableMap[widgetId]);
        var stateVariablesUpdated=this.getStateVariablesUpdated(prevState,this.state,deeplyNestedVariables);
        stateVariablesUpdated.forEach(function(updatedStateVariable){
            this.setValueOnDataCache(widgetId,updatedStateVariable,this.state[updatedStateVariable]);
        },this);
    },
    getStateVariablesUpdated: function(prevState,currentState,deeplyNestedVariables) {
        var variablesToCheck=this.getStateVariableNames();
        var variablesUpdated=[];
        variablesToCheck.forEach(function(variable){
            var isVariableActuallyUpdated=JSON.stringify(prevState[variable])!==JSON.stringify(currentState[variable]);
            var canIncludeVariable=deeplyNestedVariables.includes(variable) ? true : isVariableActuallyUpdated;
            if(canIncludeVariable){
                variablesUpdated.push(variable);
            }
        });
        return variablesUpdated;
    },
    getStateVariableNames:function(){
        var sessionStateVariableMap=this.getSessionStateVariableMap();
        var widgetId=Object.keys(sessionStateVariableMap)[0];
        return Object.keys(sessionStateVariableMap[widgetId]);
    },
    getDeepNestedVariables:function(mapping){
        var variablesMapping=Object.keys(mapping);
        var deeplyNestedVariables=[];
        variablesMapping.forEach(function(variable){
            if(Boolean(mapping[variable].isDeeplyNested)){
                deeplyNestedVariables.push(variable);
            }
        });
        return deeplyNestedVariables;

    },
    getValueFromDataCache:function(initialValue,widgetId,propertyName){
        var widgetObjectInCache=Skilltron.app.StaticDataHelper.getDataFromCache(widgetId);
        if(widgetObjectInCache){
            var savedData=JSON.parse(widgetObjectInCache);
            var cachedValue=savedData[propertyName];
            if(cachedValue){
                return cachedValue;
            }else{
                return initialValue;
            }
        }
        return initialValue;
    },
    setValueOnDataCache:function(widgetId,propertyName,value){
        var oldWidgetObjectInCache=Skilltron.app.StaticDataHelper.getDataFromCache(widgetId);
        var dataToSave={};
        if(oldWidgetObjectInCache){
            dataToSave=JSON.parse(oldWidgetObjectInCache);
        }
        dataToSave[propertyName]=value;
        Skilltron.app.StaticDataHelper.setDataInCache(widgetId,JSON.stringify(dataToSave));
    },
    isConsumerImplementingSession: function (){
        if(Utils.isFunction(this.getSessionStateVariableMap)){
            return true;
        };
        throw "Consumer should implement getSessionStateVariableMap()";
    }
};

module.exports=SkilltronUI.mixin.SessionPersisterMixin;