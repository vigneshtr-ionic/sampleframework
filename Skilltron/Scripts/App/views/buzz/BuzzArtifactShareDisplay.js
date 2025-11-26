Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzArtifactShareDisplay = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        artifact: React.PropTypes.object.isRequired,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            userContext: Skilltron.app.AppHelper.UserContexts.LEARNER
        }
    },

    getInitialState: function () {
        return {
            allowedSkills:[],
            allowedPrograms:[],
            availableTeams:[],
            currentBuzzType: 1
        };
    },

    componentDidMount: function () {
        var me = this;
        var promisesList = [];
        promisesList.push(new Promise(function(resolve, reject){
                                var getBuzzPostTypesOperation = new Heuristix.AjaxCaller({
                                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostTypes"),
                                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                                    callback: function (data) {
                                        resolve(JSON.parse(data));
                                    }
                                });
                                getBuzzPostTypesOperation.submitRequest();
                            }));
        var promiseCallBackFn = null;
        if(this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER)
        {
            promiseCallBackFn = this.getAllowedSkillsForLearner
        } else {
            promiseCallBackFn = this.getAllowedSkillsForTrainer;
        }

        promisesList.push(new Promise(promiseCallBackFn));
        if (this.props.user.isLearningTeamsEnabled()) {
            promisesList.push(new Promise(function (resolve, reject) {
                var getTeamsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/getMyTeamNames"),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                    userName: me.props.user.userName,
                    callback: function (data) {
                        resolve(JSON.parse(data));
                    }
                });
                getTeamsOperation.submitRequest();
            }));
        } else {
            /**
                Adding a dummy promise so that when all the 
                promises are resolved, the results order is maintained
                for the handler
             */
            promisesList.push(new Promise(function (resolve, reject) {
                setTimeout(resolve, 100);
            }));
        }
        promisesList.push(new Promise(function (resolve,reject) {
            var getUserSkillInfo = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getUserSkillInfo?programId=0&userContext={0}&contextId=0".format(me.props.userContext)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    resolve(JSON.parse(data));
                }
            });
            getUserSkillInfo.submitRequest();
        }));

        Promise.all(promisesList).then(this.updateAndRenderBuzzView.bind(this));
    },

    updateAndRenderBuzzView: function (results) {
      var buzzTypes     =   (results[0] || []);
      var skillSets     =   (results[1] || []);
      var teamsData     =   (results[2] || []);
      var userSkillInfo   =   (results[3] || {});

        var allowedSKills = [];
        var allowedPrograms =[];
        skillSets.forEach(function (skill) {
            allowedSKills.push(new Skilltron.model.Skill(skill));
            var index = allowedPrograms.findIndex(function (program) {
                return program.programId === skill.programId;
            });
            if (index === -1) {
                allowedPrograms.push({
                    programId: skill.programId,
                    programName: skill.programName
                });
            }
        });


        if (userSkillInfo.userSkillRoleInfo) {
            var skillPermissionIds = userSkillInfo.userSkillRoleInfo.permissions.map(function (p) {
                return p.permissionId;
            });
            this.props.user.setSubjectLevelPermissions(skillPermissionIds);
            this.props.user.setSubjectLevelPermissionsWithMeta(userSkillInfo.userSkillRoleInfo.permissions);
        }

        this.setState({
            buzzTypes:buzzTypes,
            allowedSkills: allowedSKills,
            allowedPrograms: allowedPrograms,
            availableTeams: teamsData
        },function () {
            this.goToCreationView();
        });
    },

    showFetchingMessage: function () {
        var content =   <div className={"fetching-msg"}>
                                {S.getLocaleText("artifactView.shareArtefactInProgress").format(this.props.artifact.artifactType)}
                        </div>
        return  this.getDataToDisplay(content)
    },


    showEmptyData: function () {
        var content =   <div className={"fetching-msg"}>
                            {"No data to display"}
                        </div>
        return  this.getDataToDisplay(content)
    },

    showData: function () {
      return  this.getDataToDisplay(this.getBuzzForm())
    },


    getDataToDisplay: function (data) {
        return <div className={"bg-overlay"}>
            <div className={"learner-analytics-list-visible"}>
                <div className="header-row">
                    <div
                        className="head-name">{S.getLocaleText("artifactView.artifactShareMsg")}</div>

                    <AppButton
                        buttonIconCls={"icon-close-delete"}
                        clickHandler={this.props.onCancel}
                        buttonLabel=""
                        buttonCls="btn-close"
                    />
                </div>
                {data}
            </div>
        </div>
    },

    getAllowedSkillsForTrainer: function (resolve,reject) {
        var apiToCall = "{0}/{1}".format("api/skill/getSkillsForSkillMaster", 0)
        var getSkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                resolve(JSON.parse(responseText))
            }
        });
        getSkillsOperation.submitRequest();
    },

    getAllowedSkillsForLearner: function (resolve,reject) {
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: this.props.user.userName
        }).then(function(skillsData){
            resolve(skillsData);
        });
    },

    goToCreationView: function () {
        var buzzPostShareType = this.getBuzzShareTypeForArtifact();
        // Add the created BuzzPost to state
        var newBuzzPost = new Skilltron.model.BuzzPostItem({
            createdBy: this.props.user.userId,
            authorName: this.props.user.getFullName(),
            buzzPostType: this.state.currentBuzzType,
            authorProfileImage: this.props.user.userImage,
            buzzPostShareType: buzzPostShareType,
            isNewPost: true
        });

        var creationOptions = this.getBuzzCreationOptions();
        if (creationOptions.allowedShareOptions) {
            newBuzzPost.buzzPostShareType = creationOptions.allowedShareOptions[0];
        }
        if (this.props.isForShareModule) {
            newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE;
        }

        var artifact = this.props.artifact;
        var buzzContent = artifact.artifactType ? S.getLocaleText("artifactView.shareArtefactMessage").format(artifact.artifactType) : S.getLocaleText("artifactView.shareModuleMessage").format(artifact.name);
        newBuzzPost.buzzPostMetaData = artifact.artifactType ? ( JSON.stringify({
                                            actionContext: Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT,
                                            contextId: artifact.moduleId,
                                            actionUrl: artifact.getShareUrl(),
                                            contextMeta: {
                                                artifactType: artifact.artifactType,
                                                thumbnail: artifact.getModuleImageUrl(),
                                                title: artifact.name,
                                                sourceImage: artifact.moduleTypeImageUrl,
                                                description: artifact.description
                                            }
                                        })) : ( JSON.stringify({
                                            actionContext: Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.MODULE,
                                            contextId: artifact.moduleId,
                                            actionUrl: artifact.getShareUrl(),
                                            contextMeta: {
                                                artifactType: artifact.artifactType,
                                                thumbnail: artifact.getModuleImageUrl(),
                                                title: artifact.name,
                                                sourceImage: artifact.moduleTypeImageUrl,
                                                moduleType: artifact.moduleType,
                                                description: artifact.description
                                            }
                                        }));

        newBuzzPost.buzzPostContent= buzzContent;

        newBuzzPost.setNew(true);

        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            buzzPostData: newBuzzPost
        }, function () {
            Skilltron.app.AppHelper.storeBuzzType(this.state.currentBuzzType);
        });
    },

    getBuzzShareTypeForArtifact: function () {
        return Skilltron.model.BuzzPostItem.ShareTypes.ALL;
    },

    getBuzzCreationOptions: function () {
        var creationOptions = {};
        var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
            return buzzType.buzzPostTypeId === 1;
        }, this);
        if (currentBuzzType && currentBuzzType.typeMeta) {
            var typeMeta = JSON.parse(currentBuzzType.typeMeta);
            creationOptions = typeMeta.creation;
        }
        return creationOptions;
    },



    getBuzzForm: function () {
        var contextId = this.props.isForShareModule ? this.props.artifact.moduleId : 0;
        return                 <SkilltronUI.view.buzz.BuzzPostCreationForm ctrCls={"buzz-home-container " + this.props.ctrCls}
                                                                           user={this.props.user}
                                                                           isSpecificUser={false}
                                                                           isTeamSpecific={false}
                                                                           buzzPostData={this.state.buzzPostData}
                                                                           allowedSkills={this.state.allowedSkills}
                                                                           availableBuzzTypes={this.state.buzzTypes}
                                                                           currentShareType={this.getBuzzCreationOptions()}
                                                                           allowedPrograms={this.state.allowedPrograms}
                                                                           availableTeams={this.state.availableTeams}
                                                                           onCancel={this.props.onCancel}
                                                                           onSave={this.props.onCancel}
                                                                           contextId={contextId}
                                                                           programId={0}
                                                                           isAttachmentAllowed={false}
                                                                           onPost={this.props.onCancel}
                                                                           isForShareModule={this.props.isForShareModule}
                                                                           renderBackButton = {false}
                                                                           showAllOption={this.props.isForShareModule}/>;
    }

});
