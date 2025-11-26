Utils.namespace("Skilltron.model");

Skilltron.model.TopicLiveClass = (function () {
    var TopicLiveClass = function (classInfo) {
        classInfo = classInfo || {};
        this.classId = classInfo.classId || 0;
        this.className = classInfo.classDescription || "";
        this.liveSessionId = classInfo.liveSessionId || 0;
        this.prepareUrl = classInfo.prepareUrl || "";

        this.attendedOn = classInfo.attendedOn || "";
        this.commencedOn = classInfo.commencedOn || "";
        this.classUrl = classInfo.classUrl || "";
        this.didAttendLiveClass = classInfo.didAttend === true;
        this.isPersonalized = classInfo.isPersonalized;
        this.scheduleDate = "";
        this.sessionDuration = "";
        if(classInfo.scheduleMetaData){
            this.initScheduleDate(classInfo.scheduleMetaData);
        }
    };

    Utils.extend(TopicLiveClass.prototype, {
        setClassId: function (classId) {
            this.classId = classId;
        },

        setName: function (name) {
            this.className = name;
        },

        getClassCommencedDate: function(){
            return new Date(this.commencedOn);
        },

        getAttendedDate: function(){
            return new Date(this.attendedOn);
        },

        isClassPersonalised: function(){
            return this.isPersonalized;
        },

        initScheduleDate: function(metaData){
            var metaDataObject = JSON.parse(metaData);
            this.scheduleDate =  metaDataObject.sessionStartDate;
            this.sessionDuration = metaDataObject.sessionDuration;
        },

        isSchedulingDataPresent:function(){
            return this.scheduleDate !== null ;
        },

        getScheduleDate: function(){
            return this.scheduleDate;
        },

        getSessionDuration: function(){
            return this.sessionDuration;
        },

        getLiveSessionId: function(){
            return this.liveSessionId;
        },

        markAsAttended:function(){
            this.didAttendLiveClass = true;
            this.attendedOn = new Date();
        }

    });

    return TopicLiveClass;
})();

module.exports = Skilltron.model.TopicLiveClass;
