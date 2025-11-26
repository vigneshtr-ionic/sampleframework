Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.buzz");

SkilltronUI.view.corporate.buzz.CreateBuzzPostView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        onPost: React.PropTypes.func.isRequired
    },

    getDefaultProps: function () {
        return null;
    },

    getInitialState: function () {
        return {
            buzzPostContent: "",
            selectedScopeValue: null,
            newBuzzPost: null,
            allowedSkills: [],
            isPosting: false
        };
    },

    componentDidMount: function () {
        this.getAllowedSkills();
    },

    render: function () {
        var me = this;
        return (
            <div className={"create-buzz-post-view"}>
                <div className={"post-container"}>
                    <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail buzz-user-image"
                                                 imageUrl={this.props.user.getThumbnailUrl()}/>
                    {/*<Scrollbars autoHide={true} className={"buzz-post-text-scrollbar"}>

                    </Scrollbars>*/}
                    <div className={"buzz-post-text"}>
                        <SkilltronUI.util.ExpandingTextArea
                            key={this.state.isPosting}
                            placeholder={"Some thoughts I wanted to share..."}
                            isRequired={true} focused={true}
                            ref="buzzPostContentRefLandingPage" ctrCls="buzz-input-item"
                            onChange={this.requestChange("buzzPostContent", "buzzPostContentRefLandingPage")}
                            value={this.state.buzzPostContent}/>
                    </div>
                </div>
                <div className={"buzz-function-container"}>
                    <div className={"post-attachments-container"}>
                        {/*<AppButton buttonIconCls={"icon-attachment-new"} buttonCls={"buzz-function-buttons"}/>
                        <AppButton buttonIconCls={"icon-mic-new"} buttonCls={"buzz-function-buttons"}/>
                        <AppButton buttonIconCls={"icon-camera-new"} buttonCls={"buzz-function-buttons"}/>*/}
                    </div>
                    <div className={"post-configure-container"}>
                        {this.getDropDownForPostScope()}
                        <AppButton buttonLabel={this.state.isPosting ? "Posting..." : "Post"} buttonCls={"post-now"}
                                   clickHandler={me.generateBuzzPost}/>
                    </div>
                </div>
            </div>
        );
    },

    getDropDownForPostScope: function () {
        var placeholderText = "Select a {0}".format(S.getLocaleText("common.skill"));
        return (
            <SelectControl
                placeholder={placeholderText}
                clearable={false}
                searchable={false}
                onChange={this.updateSelectedDropDown}
                ref={"create-post-dropdown"}
                isLoading={this.state.allowedSkills.length === 0}
                className={"create-buzz-select-control"}
                value={this.state.selectedScopeValue}
                options={this.state.allowedSkills}
                arrowRenderer={function (props) {
                    return (
                        <AppIcon ctrCls={"dropdown-arrow {0}".format(props.isOpen ? "rotate" : "")}
                                 iconCls={"icon-dropdown-arrow "}/>
                    );
                }}
                openOnFocus={true}
            />
        );
    },

    updateSelectedDropDown: function (selectedSkill) {
        this.setState({
            selectedScopeValue: selectedSkill.value
        });
    },

    onDropDownNotSelected: function () {
        this.refs["create-post-dropdown"].focus();
    },

    getAllowedSkills: function () {
        var that = this;

        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: this.props.user.userName
        }).then(function(skillsData){
            skillsData.forEach(function (skillData) {
                //subjects.push(new Skilltron.model.Skill(skillData));
                subjects.push({
                    value: skillData.skillId,
                    label: skillData.name,
                    isSelected: false
                });
                var index = programs.findIndex(function (program) {
                    return program.programId === skillData.programId;
                });
                if (index === -1) {
                    programs.push({
                        programId: skillData.programId,
                        programName: skillData.programName
                    });
                }
            });

            //console.log("Programs are ", programs, " and allowedSkills are ", subjects);

            that.setState({
                allowedSkills: subjects,
                allowedPrograms: programs,
            });
        });
    },

    generateBuzzPost: function () {
        if (!(this.state.buzzPostContent && this.state.buzzPostContent.length > 0)) {
            return null;
        }
        if (!this.state.selectedScopeValue) {
            return this.onDropDownNotSelected();
        }
        this.setState({
            isPosting: true
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({text: "Posting..."});
            var me = this;
            var generateBuzzPost = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/generateBuzzPostEntry/{0}/{1}".format(0, this.props.userContext)),
                callback: function (data) {
                    var response = JSON.parse(data);
                    var generatedBuzzPostId = response.buzzPostId;

                    var skillPermissionIds = response.userSkillRoleInfo.permissions.map(function (p) {
                        return p.permissionId;
                    });
                    me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    me.props.user.setSubjectLevelPermissionsWithMeta(response.userSkillRoleInfo.permissions);

                    var newBuzzPostId = JSON.parse(generatedBuzzPostId);

                    var buzzPostShareType = me.getBuzzShareTypeForUser(me);
                    // Add the created BuzzPost to state
                    var newBuzzPost = new Skilltron.model.BuzzPostItem({
                        buzzPostId: newBuzzPostId,
                        createdBy: me.props.user.userId,
                        authorName: me.props.user.getFullName(),
                        authorProfileImage: me.props.user.userImage,
                        buzzPostShareType: buzzPostShareType
                    });
                    newBuzzPost.setNew(true);

                    me.setState({
                        newBuzzPost: newBuzzPost
                    });
                    me.saveOrPublishBuzzPost(newBuzzPost);
                }
            });
            generateBuzzPost.submitRequest();
        });
    },

    saveOrPublishBuzzPost: function (buzzPost) {
        var me = this;
        var buzzPostContextType = this.getBuzzPostContextType(buzzPost);
        var buzzPostContextId = this.getBuzzPostContextId();

        var buzzPostItemToSave = new Skilltron.model.BuzzPostItem({
            buzzPostId: buzzPost.buzzPostId,
            status: Skilltron.model.BuzzPostItem.BuzzPostStatus.PUBLISHED,
            buzzPostContent: String.lineBreakToNewline(me.state.buzzPostContent),
            buzzPostShareType: buzzPost.buzzPostShareType,
            buzzPostContextType: buzzPostContextType,
            buzzPostContextId: buzzPostContextId,
            batchId: 0,
            audiences: [],
            createdBy: buzzPost.createdBy,
            authorName: buzzPost.authorName,
            authorProfileImage: buzzPost.authorProfileImage,
            attachments: []
        });

        //var message = this.props.buzzPostData.isDraft() ? S.getLocaleText("buzzView.savePostInProgress") : S.getLocaleText("buzzView.publishInprogress");

        var saveBuzzPostRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/saveBuzzPost"),
            parameterString: JSON.stringify(buzzPostItemToSave),
            callback: function (data) {
                var result = JSON.parse(data);
                if (result) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        buzzPostContent: "",
                        isPosting: false
                    }, function () {
                        me.props.onPost(buzzPostItemToSave.buzzPostId, false, true);
                    });
                    buzzPostItemToSave.setCreatedOn(new Date());
                }
                //me.props.onPost(buzzPostItemToSave, false, true);
            }
        });
        saveBuzzPostRequest.submitRequest();
    },

    getBuzzPostContextType: function (buzzPost) {
        var buzzPostContextType = 0;
        /*if (buzzPost.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
            buzzPostContextType = Skilltron.model.BuzzPostItem.BuzzPostContextTypes.SKILL;
        }*/
        buzzPostContextType = Skilltron.model.BuzzPostItem.BuzzPostContextTypes.SKILL;
        return buzzPostContextType;
    },

    getBuzzShareTypeForUser: function (that) {
        /*var ShareTypes = Skilltron.model.BuzzPostItem.ShareTypes;
        var buzzPostShareType = ShareTypes.EVERYONE;
        var buzzPermission = that.props.user.getBuzzPermissionMetaData();
        if (buzzPermission !== null) {
            if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER) {
                buzzPostShareType = ShareTypes.EVERYONE;
            } else if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER) {
                buzzPostShareType = ShareTypes.SPECIFIC_CONTEXT;
            }
            else if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER) {
                buzzPostShareType = ShareTypes.SPECIFIC_AUDIENCE;
            }
        }*/
        return Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT;
    },

    /*getTextWithBuzzPermissionLevel: function () {
        var buzzPostPlaceholderText = "";
        var buzzPermission = this.props.user.getBuzzPermissionMetaData();
        if (buzzPermission !== null) {
            if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER) {
                buzzPostPlaceholderText = "Select a {0}".format(S.getLocaleText("common.programs"));
            } else if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER) {
                buzzPostPlaceholderText = "Select a {0}".format(S.getLocaleText("common.skills"));
            }
            else if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER) {
                buzzPostPlaceholderText = "Users under {0}".format(S.getLocaleText("common.skills"));
            }
        }
        return buzzPostPlaceholderText;
    },*/

    getBuzzPostContextId: function () {
        var buzzPostContextId = 0;
        /*if (this.props.programId === 0) {
            buzzPostContextId = this.state.selectedProgramId || this.state.selectedContextId;
        }
        else {
            buzzPostContextId = this.props.programId;
        }*/
        buzzPostContextId = this.state.selectedScopeValue;
        return buzzPostContextId;
    }


});