Utils.namespace("Skilltron.model");

Skilltron.model.LearningTeam = (function () {
    var TeamClass = function (teamData) {
        teamData = teamData || {};
        this.teamId = teamData.teamId;
        this.name = teamData.teamName;
        this.description = teamData.teamDescription;
        this.teamImageUrl = teamData.teamImageUrl;
        this.teamOwnerId = teamData.teamCreatedBy;
        this.isDisabled = teamData.isDisabled !== false;
        this.memberCollection = teamData.memberCollection || [];
        this.requestedMemberCollection = teamData.requestedMemberCollection || [];
        this.userList = teamData.packageAsUserList || [];
        this.invitationFlow = false;
        this.applicableForSocial = false;
        this.applicableForContentAssignment = false;
        this.initTeamMetaData(teamData.teamMetaData);
    };

    Utils.extend(TeamClass.prototype, {

        initTeamMetaData :function(teamMetaData){    
            
            const isMetaAvailable = teamMetaData && typeof teamMetaData === "string"; 
            this.invitationFlow = isMetaAvailable ?
                (JSON.parse(teamMetaData).invitationFlow || false) : false;
            this.applicableForSocial = isMetaAvailable ?
                (JSON.parse(teamMetaData).applicableForSocial || false) : false;
            this.applicableForContentAssignment = isMetaAvailable ?
                (JSON.parse(teamMetaData).applicableForContentAssignment || false) : false;
        },

        isNew: function () {
            return this.teamId === 0;
        },

        setJourneyId: function (teamId) {
            this.teamId = teamId;
        },

        setName: function (name) {
            this.name = name;
        },

        getName: function () {
            return this.name;
        },

        setDescription: function (description) {
            this.description = description;
        },

        getDescription: function () {
            return this.description;
        },

        isAnyMembersInvited: function () {
            return (this.memberCollection.length > 1);
        },

        addTeamMember: function (toAdd, user) {
            this.memberCollection = this.memberCollection.concat(toAdd);
            this.userList = this.userList.concat(user);
        },

        removeTeamMember: function (toRemoveMemberId) {
            var toRemoveIndex = this.memberCollection.findIndex(function (memberItem) {
                return (memberItem.userId === toRemoveMemberId);
            });

            if (toRemoveIndex >= 0) {
                this.memberCollection.splice(toRemoveIndex, 1);
            }
        },

        findCurrentUser: function (currentUserId) {
            var memberItem = this.memberCollection.find(function (memberItem) {
                return (memberItem.userId === currentUserId);
            });
            return memberItem;
        },

        isTeamOwner: function (currentUserId) {
            var memberItem = this.findCurrentUser(currentUserId);
            if (memberItem) {
                return (memberItem.memberRole === TeamClass.TeamMemberRole.OWNER);
            } else {
                return false;
            }
        },

        isInvitationPending: function (currentUserId) {
            var memberItem = this.findCurrentUser(currentUserId);
            if (memberItem) {
                return (memberItem.memberStatus === TeamClass.TeamMemberStatus.INVITED);
            } else {
                return false;
            }
        },

        isUserRequested: function (currentUserId) {
            var memberItem = this.findCurrentUser(currentUserId);
            if (memberItem) {
                return (memberItem.memberStatus === TeamClass.TeamMemberStatus.REQUESTED);
            } else {
                return false;
            }
        },

        isUserEnrolled: function (currentUserId) {
            var memberItem = this.findCurrentUser(currentUserId);
            if (memberItem) {
                return (memberItem.memberStatus === TeamClass.TeamMemberStatus.ENROLLED);
            } else {
                return false;
            }
        },

        isUserRejected: function (currentUserId) {
            var memberItem = this.findCurrentUser(currentUserId);
            if (memberItem) {
                return (memberItem.memberStatus === TeamClass.TeamMemberStatus.REJECTED);
            } else {
                return false;
            }
        },

        setCurrentUserStatus: function (status, currentUserId) {
            var memberItem = this.memberCollection.find(function (memberItem) {
                return (memberItem.userId === currentUserId);
            });
            if (memberItem) {
                memberItem.memberStatus = status;
            }
        },

        getStatusForMember: function (memberItem) {
            var toReturn = "";
            if (memberItem.memberRole === TeamClass.TeamMemberRole.OWNER) {
                toReturn = S.getLocaleText("teamsView.ownerLabel");
            } else {
                switch (memberItem.memberStatus) {
                    case TeamClass.TeamMemberStatus.INVITED:
                        toReturn = S.getLocaleText("teamsView.inviteSentLabel");
                        break;
                    case TeamClass.TeamMemberStatus.ENROLLED:
                        toReturn = this.isApplicableForContentAssignment() ? '' : S.getLocaleText("teamsView.invitationAcceptedLabel");
                        break;
                    case TeamClass.TeamMemberStatus.REJECTED:
                        toReturn = S.getLocaleText("teamsView.invitationRejectedLabel");
                        break;
                }
            }

            return toReturn;
        },

        isInvitationFlowEnabled : function () {
            return this.invitationFlow 
        },
        isApplicableForSocial : function () {
            return this.applicableForSocial
        },
        isApplicableForContentAssignment : function () {
            return this.applicableForContentAssignment
        },

        isMyTeam: function(currentUserId){
            return this.teamOwnerId === currentUserId || (this.isUserEnrolled(currentUserId) && !this.isApplicableForContentAssignment())
        }
        
    });

    //// ENUMs
    TeamClass.TeamMemberStatus = {
        INVITED: 1,
        ENROLLED: 2,
        REJECTED: 3,
        UNENROLLED: 4,
        REQUESTED: 5
    };

    TeamClass.TeamMemberRole = {
        OWNER: 0,
        MEMBER: 1
    }

    TeamClass.MemberPositions = [{
        left:"40%",
        top: "0%",
        class: ""
    },{
        left:"7%",
        top: "14%",
        class: ""
    },{
        left:"calc(100% - 220px)",
        top: "18%",
        class: "left-pop"
    },{
        left:"32%",
        top: "32%",
        class: ""
    },{
        left:"0%",
        top: "46%",
        class: ""
    },{
        left:"65%",
        top: "50%",
        class: "left-pop"
    },{
        left:"18%",
        top: "70%",
        class: "left-pop"
    },{
        left:"53%",
        top: "calc(100% - 90px)",
        class: ""
    },{
        left:"15%",
        top: "70%",
        class: ""
    }]

    return TeamClass;
})();

module.exports = Skilltron.model.Team;
