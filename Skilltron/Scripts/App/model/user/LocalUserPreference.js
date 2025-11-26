Utils.namespace("Skilltron.model");

Skilltron.model.LocalUserPreference=(function(){
    var LocalUserPreferenceClass=function(userPreference){
        userPreference=userPreference || {};
        this.userId=userPreference.userId || 0;
        this.dbPointer=userPreference.dbPointer || "";
        this.prevLeaderBoardRank=userPreference.prevLeaderBoardRank || 0;
        this.trainerProgramsSortBy=userPreference.trainerProgramsSortBy || null;
        this.trainerSkillsSortBy=userPreference.trainerSkillsSortBy || null;
        this.trainerModulesSortBy=userPreference.trainerModulesSortBy || null;
        this.trainerMicroServicesSortBy = userPreference.trainerMicroServicesSortBy || null;
    };

    Utils.extend(LocalUserPreferenceClass.prototype,{
        getPrevLeaderBoardRank:function(){
            var currentUserPreference=LocalUserPreferenceClass.getCurrentLocalUserPreference(this.userId,this.dbPointer);
            return currentUserPreference.prevLeaderBoardRank || 0;
        },
        setPrevLeaderBoardRank:function(leaderboardRank){
            this.setPreference("prevLeaderBoardRank",leaderboardRank);
        },
        getTrainerProgramsSortBy:function(){
            var currentUserPreference=LocalUserPreferenceClass.getCurrentLocalUserPreference(this.userId,this.dbPointer);
            return currentUserPreference.trainerProgramsSortBy || null;
        },
        setTrainerProgramsSortBy:function(sortBy){
            this.setPreference("trainerProgramsSortBy",sortBy);
        },
        getTrainerSkillsSortBy:function(){
            var currentUserPreference=LocalUserPreferenceClass.getCurrentLocalUserPreference(this.userId,this.dbPointer);
            return currentUserPreference.trainerSkillsSortBy;
        },
        setTrainerSkillsSortBy:function(sortBy){
            this.setPreference("trainerSkillsSortBy",sortBy);
        },
        getTrainerModulesSortBy:function(){
            var currentUserPreference=LocalUserPreferenceClass.getCurrentLocalUserPreference(this.userId,this.dbPointer);
            return currentUserPreference.trainerModulesSortBy;
        },
        getTrainerMicroServicesSortBy:function(){
            var currentUserPreference=LocalUserPreferenceClass.getCurrentLocalUserPreference(this.userId,this.dbPointer);
            return currentUserPreference.trainerMicroServicesSortBy;
        },
        setTrainerModulesSortBy:function(sortBy){
            this.setPreference("trainerModulesSortBy",sortBy);
        },
        setPreference:function(prefName, prefValue){
            var currentUserPreference = LocalUserPreferenceClass.getCurrentLocalUserPreference(this.userId,this.dbPointer);
            currentUserPreference[prefName]=prefValue;
            LocalUserPreferenceClass.setCurrentLocalUserPreference(currentUserPreference);
        }


    });

    LocalUserPreferenceClass.getCurrentLocalUserPreference=function(userId,dbPointer){
        var localPreferenceKey=LocalUserPreferenceClass.getKey(userId,dbPointer);
        var currentLocalUserPreference=localStorage.getItem(localPreferenceKey);
        try{
            currentLocalUserPreference = JSON.parse(Skilltron.app.EncryptionHelper.doAESDecryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, currentLocalUserPreference));
        } catch {
            currentLocalUserPreference = JSON.parse(currentLocalUserPreference);
        }
        if(currentLocalUserPreference){
            return new LocalUserPreferenceClass(currentLocalUserPreference);
        }else{
            return null;
        }
    };

    LocalUserPreferenceClass.setCurrentLocalUserPreference=function(userPreference){
        var encyptedUserPreference = Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, JSON.stringify(userPreference));
        if(!(userPreference instanceof LocalUserPreferenceClass)){
            throw "User Preference should be an instance of LocalUserPreference class";
        }else{
            // var localUserPreference=JSON.stringify(userPreference);
            var preferenceKey=LocalUserPreferenceClass.getKey(userPreference.userId,userPreference.dbPointer);
            localStorage.setItem(preferenceKey,encyptedUserPreference);
        }
        return userPreference;
    };

    LocalUserPreferenceClass.removeCurrentLocalUserPreference=function(userId,dbPointer){
        var localPreferenceKey=LocalUserPreferenceClass.getKey(userId,dbPointer);
        localStorage.removeItem(localPreferenceKey);
    };

    LocalUserPreferenceClass.getKey=function(userId,dbPointer){
        var localPreferenceKey=userId.toString()+","+dbPointer+",localPreference";
        return localPreferenceKey;
    };

    return LocalUserPreferenceClass;


})();

module.exports = Skilltron.model.LocalUserPreference;
