Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.SkillDetailedView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],

    propTypes: {
        skillId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        viewType: React.PropTypes.number
    },

    getInitialState: function () {
        var isLeftPanelClose = this.isLeftPanelClosed();
        return {
            programId: null,
            selectedViewType: 1, // 1 - Modules, 2 - Buzz
            viewState: 1, // 1- Default; 2 - User listing for adding users to skill; 3 - View user profile document
            selectedSkillRoleForUserAddition: null,
            users: [],
            skill: {},
            userRoleGroup:[],
            modulesCount: 0,
            userSkillRoleInfo: null,
            isLeftPaneCollapsed: isLeftPanelClose || false,
            fixedTopBarOpacity: 0,
            currentDeletingItem: null // it points to a user (from the skill) who may be getting removed from the Skill.
        }
    },

    componentDidMount: function () {
        var me = this;
        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillDetailsById/{0}/{1}"
                .format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillDetails = JSON.parse(data);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    users: skillDetails.users || [],
                    programId: skillDetails.skill.programId,
                    skill: new Skilltron.model.Skill(skillDetails.skill),
                    allSkillRoles: skillDetails.allSkillRoles || [],
                    modulesCount: skillDetails.modulesCount || 0,
                    userSkillRoleInfo: skillDetails.userSkillRoleInfo
                }, function () {
                    me.populateRoleDetailsUnderSkill();
                    var isMobileOrTabletPortariat = (Heuristix.support.isMobilePhone() || (Heuristix.support.isTablet() && (window.innerHeight > window.innerWidth)));
                    if (isMobileOrTabletPortariat && me.refs.containerElement) {
                        var ctr = ReactDOM.findDOMNode(me.refs.containerElement);
                        if (ctr) {
                            ctr.addEventListener("scroll", me.handleScrollOnMobileUI);
                        }
                    }
                });
            }
        });
        getModulesOperation.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () {
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.OFFLINE_NOT_AVAILABLE
                });
            }
        });
    },

    populateRoleDetailsUnderSkill: function () {
        var me = this;
        var getRoleDetailsUnderSkill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getRoleDetailsUnderSkill/{0}/{1}"
                .format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillDetails = JSON.parse(data);
                var skillPermissionIds = skillDetails.userSkillRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                me.setState({
                    allSkillRoles: skillDetails.allSkillRoles || [],
                    userSkillRoleInfo: skillDetails.userSkillRoleInfo
                });
            }
        });
        getRoleDetailsUnderSkill.submitRequest();
    },

    componentWillUnmount: function () {
        // Clearing the Skill permissions set on user object
        this.props.user.setSubjectLevelPermissions(null);

        if (Heuristix.support.isMobilePhone() && this.refs.containerElement) {
            var ctr = ReactDOM.findDOMNode(this.refs.containerElement);
            if (ctr) {
                ctr.removeEventListener("scroll", this.handleScrollOnMobileUI);
            }
        }
    },

    showEmptyData: function () {
        return false;
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar skill-detail-fetching-ctr",
            S.getLocaleText("skillDetailedView.fetchingInProgress"), true);
    },

    showOfflineNotAvailableMessage: function () {
        var goBack = function () {
            window.history.back();
        };
        return (
            <SkilltronUI.util.EmptyDataView ctrCls="light-background" iconCls="icon-not-allowed"
                                            displayMsg={S.getLocaleText("skillDetailedView.offlinemode.unavailableMessage")}
                                            displayAddBtn={true}
                                            btnLabel={S.getLocaleText("skillDetailedView.offlinemode.backToSkillsButton")}
                                            btnIconCls="icon-back"
                                            onAdd={goBack}/>);
    },

    showData: function () {
        var rightPane, currentViewName = "";
        var isMobileOrTabletPortrait = (Heuristix.support.isMobilePhone() ||
            (Heuristix.support.isTablet() && (window.innerHeight > window.innerWidth)));
        if (this.state.viewState === 1) {
            var skillDetailTabs = [];
            skillDetailTabs.push({
                name: S.getLocaleText("common.modules"),
                url: '/skillarea/' + this.props.skillId + '/modules',
                iconCls: 'icon-modules',
                ctrCls: "modules",
                active: this.props.viewType === V.SkillDetailedViewTypes.MODULES
            });

            skillDetailTabs.push({
                name: S.getLocaleText("common.buzz"),
                url: '/skillarea/' + this.props.skillId + '/buzz',
                iconCls: 'icon-buzz',
                ctrCls: "buzz",
                active: this.props.viewType === V.SkillDetailedViewTypes.BUZZ
            });

            if (isMobileOrTabletPortrait) {
                skillDetailTabs.push({
                    name: S.getLocaleText("common.colleagues"),
                    url: '/skillarea/' + this.props.skillId + '/colleagues',
                    iconCls: 'icon-modules',
                    ctrCls: "userlisting",
                    active: this.props.viewType === V.SkillDetailedViewTypes.USERLISTING
                });
            }

            if (this.props.user.skillPermissions !== null && this.props.user.canViewSkillAnalytics()) {
                skillDetailTabs.push({
                    name: S.getLocaleText("common.analytics"),
                    url: '/skillarea/' + this.props.skillId + '/analytics',
                    iconCls: 'icon-analytics',
                    ctrCls: "analytics",
                    active: this.props.viewType === V.SkillDetailedViewTypes.ANALYTICS
                });
            }

            var tabView = null;
            switch (this.props.viewType) {
                case V.SkillDetailedViewTypes.MODULES:
                    tabView = <SkilltronUI.view.skilldetail.ModulesView
                        uiStateId={this.state.programId + "-" + this.props.skillId + "-" + "skillpage-modulesview"}
                        ctrCls="items-under-skill skill-tab-container"
                        skillId={this.props.skillId}
                        userContext={this.props.userContext}
                        skillName={this.state.skill.name}
                        onModerationMode={this.changeSidePanelState}
                        includeSkillNameInHeading={this.state.isLeftPaneCollapsed}
                        user={this.props.user}/>;
                    currentViewName = "modules";
                    break;
                case V.SkillDetailedViewTypes.BUZZ:
                    tabView = <SkilltronUI.view.buzz.BuzzView
                        uiStateId={this.state.programId + "-" + this.props.skillId + "-" + "skillpage-buzzview"}
                        ctrCls="items-under-skill skill-tab-container"
                        contextId={this.props.skillId}
                        programId={this.state.programId}
                        user={this.props.user}
                        userContext={this.props.userContext}
                        buzzPosts={[]}/>;
                    currentViewName = "buzz";
                    break;
                case V.SkillDetailedViewTypes.ANALYTICS:
                    tabView = <SkilltronUI.view.skills.SkillLevelAnalyticsDashboard
                        ctrCls="items-under-skill skill-tab-container"
                        skillId={this.props.skillId}
                        skillName={this.state.skill.name}
                        userContext={this.props.userContext}
                        user={this.props.user}/>;
                    currentViewName = "analytics";
                    break;
                case V.SkillDetailedViewTypes.USERLISTING:
                    tabView = '';
                    currentViewName = "userlisting";
                    break;
            }

            rightPane = (
                <div className="col-md-8 items-under-skill-ctr">
                    {isMobileOrTabletPortrait ? "" : tabView}
                    <TabbedComponent ctrCls="skill-detail-tabs" tabs={skillDetailTabs}/>
                    {this.displayUsersUnderRole()}
                </div>);
        } else if (this.state.viewState === 2) {
            rightPane = (
                <div className="col-md-8 items-under-skill-ctr">
                    {this.getUserListWidget()}
                    {this.displayUsersUnderRole()}
                </div>);
        } else if (this.state.viewState === 3) {
            rightPane = (<SkilltronUI.util.UserProfileDocumentViewer closeHandler={this.closeUserProfile}
                                                                     ctrCls={"col-md-8 user-profile-doc-container"}
                                                                     documentLink={this.state.profileDocumentLink}/>);
        }

        var ctrCls = "row v-span-viewport-below-top-bar skill-details {0} {1}"
                .format(currentViewName, this.state.isLeftPaneCollapsed ? "collapsed" : ""),
            isSkillMaster = Skilltron.model.User.isTeacher(this.props.userContext),
            collarBtnCls = this.state.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";

        var svgImageCls = (Skilltron.app.SimpleFileHelper.isSVGImage(this.state.skill.getPosterImage())) ? "svg-image" : "",
            svgContainerCls = (Skilltron.app.SimpleFileHelper.isSVGImage(this.state.skill.getPosterImage())) ? "svg-image-container" : "";
        var skillRoleNames = this.state.allSkillRoles.map(function (skillRole) {
            return skillRole.roleName;
        });

        var fixedTopbar = "";
        if (isMobileOrTabletPortrait) {
            var opacityStyle = {
                opacity: this.state.fixedTopBarOpacity
            };
            fixedTopbar = <div className="skill-name-fixed-top-bar" style={opacityStyle}>{this.state.skill.name}</div>;
        }

        var mainContent;
        if (isMobileOrTabletPortrait && this.props.viewType !== V.SkillDetailedViewTypes.USERLISTING) {
            mainContent = tabView;
        } else {
            var canManageUsers = (this.props.user.skillPermissions !== null && this.props.user.canManageSkillUsers());
            var itemsToRender =[];
            var addToCategoryButton = "";

            skillRoleNames.forEach(function(category){

                if(isSkillMaster && canManageUsers) {
                    addToCategoryButton =  <AppButton buttonIconCls="icon-add2" buttonData={category}
                                                      buttonCls="category-add-user pull-right hidden-xs hidden-sm"
                                                      clickHandler={this.proceedToAddUsersUnderSkillRole}/>;
                }

                var userCount = this.getCategoryCount(category);
                var handlerFn = userCount !== 0 ? this.fetchUserUnderRole.bind(null,category) : Utils.emptyFn;
                itemsToRender.push(
                    <div className={"category-item " } key={category} onClick={handlerFn}
                         data-category={category}>
                        <AppIcon ctrCls={"item-handle {0}".format( this.state.currentRole !== category? "expanded": "")} iconCls="icon-next"/>
                        <div className="item-text">{"{0} ({1})".format(category,userCount)}</div>
                        {this.state.fetchingUserFor === category ? <div className="loading-spinner"/> : null}
                        {addToCategoryButton}
                    </div>);
            },this);

            mainContent = (
                <div className="user-mapping-container skill-tab-container">
                    <div className={"categorized-user-listing " + this.props.ctrlCls}>
                        {itemsToRender}
                    </div>
                </div>);
        }

        var skillImage = this.state.skill.getPosterImage() || Skilltron.model.Skill.getDefaultSkillPlaceHolderImage();
        return (
            <div className={ctrCls}>
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back" clickHandler={this.backToSkills}/>
                <div className="col-xs-12 col-md-4 skill-detail-container" ref="containerElement">
                    <AppButton buttonCls={"collapsable-collar hidden-xs " + collarBtnCls}
                               buttonIconCls="icon-next" clickHandler={this.toggleLeftPane}/>
                    {fixedTopbar}
                    <div className="skill-detail-wrapper">
                        <div className={"skill-details " + svgContainerCls}>
                            <SkilltronUI.util.SlickImage ctrCls="slidable-slick-image" imageUrl={skillImage} />
                            {/*<AppIcon iconCls={"icon-international-finance"} ctrCls={"skill-image"}/>*/}
                            <div className={"skill-detail {0}".format(this.state.isLeftPaneCollapsed ? "hidden":"")}>
                                <div className="skill-name" title={this.state.skill.name}>{this.state.skill.name}</div>
                                <SkilltronUI.util.ScalarDisplay ctrCls="module-count" clsName="icon-modules"
                                                                displayValue={this.state.modulesCount}
                                                                caption={S.getLocaleText("common.modules")}/>
                            </div>
                            <div className="gradient-overlay" />
                        </div>
                    </div>

                    {mainContent}
                </div>
                {rightPane}
            </div>
        );
    },

    getCategoryCount:function(category) {
        var usersUnderCategory = this.state.allSkillRoles.find(function (role) {
            return role.roleName === category;
        }, this);

        return usersUnderCategory.userCount;
    },

    fetchUserUnderRole: function(roleName){
        var me = this;
        var roleUsers = this.state.userRoleGroup.find(function(role){
            return role.category === roleName;
        });

        if(roleUsers) {
            me.setState({
                usersUnderRole:roleUsers.users,
                currentRole:roleName,
                fetchingUserFor:"",
                showUsersUnderRole:true
            })
        }
        else {
            me.setState({
                fetchingUserFor: roleName
            });
            var mergeUsersWithUDF = function (userList) {
                var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
                    parameterString: JSON.stringify(userList.map(function (user) {
                        return user.userId
                    })),
                    callback: function (response) {
                        var usersMetaData = JSON.parse(response);
                        userList.forEach(function (userData) {
                            userData['userFullName'] = "{0} {1}".format(userData.firstName, userData.lastName);
                            userData['userImage'] = userData['profilePic'];
                            var userMetaInfo = usersMetaData.find(function (userInfo) {
                                return userInfo.userId === userData.userId
                            });
                            userData.userDefinedFields = userMetaInfo.userDefinedFields;
                            userMetaInfo.userDefinedFields.forEach(function (udfData,index) {
                                userData[Skilltron.model.UserDefinedField.getFormattedFieldKey(udfData.fieldName)] = udfData.fieldValue;
                                userData["metadata_"+index] = udfData.fieldValue;
                            });
                        });
                        var userGroup = {
                            category: roleName,
                            users: userList
                        };

                        var userRoleGroup = me.state.userRoleGroup;
                        userRoleGroup.push(userGroup);

                        me.setState({
                            usersUnderRole: userList,
                            currentRole: roleName,
                            fetchingUserFor: "",
                            showUsersUnderRole: true,
                            userRoleGroup: userRoleGroup
                        })

                        // onFetchingCompletion(userList);
                    }
                });
                getUserDefinedFieldsOfUsersOperation.submitRequest();
            }

            var getUsersOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getUsersUnderRole/{0}/{1}/{2}"
                    .format(this.props.skillId, this.props.userContext, roleName)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: this.props.user.userName,
                callback: function (data) {
                    var userList = JSON.parse(data);
                    mergeUsersWithUDF(userList);
                    me.setState({
                        usersUnderRole: userList
                    });

                }
            });
            getUsersOperation.submitRequest();
        }
    },

    toggleLeftPane: function () {
        this.setState({
            isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
        }, this.updateLocalUserPreference);
    },


    changeSidePanelState: function (state) {
        this.setState({
            isLeftPaneCollapsed: state
        });
    },

    updateLocalUserPreference: function () {
        var me = this;
        var leftPaneCollapse = {};
        var pagePreference = {};
        var userPreference = {};
        var existingPreference = localStorage.getItem("skilltronPreferences");
        var dbPointer = this.props.user.dbPointer;
        var userId = this.props.user.userId;
        if (existingPreference !== null) {
            existingPreference = JSON.parse(JSON.parse(JSON.stringify(existingPreference)));
            if (typeof existingPreference[dbPointer] != 'undefined') {
                if (typeof existingPreference[dbPointer][userId] != 'undefined') {
                    existingPreference[dbPointer][userId]["skillDetailedView"]["isLeftPaneCollapsed"] = this.state.isLeftPaneCollapsed;
                }
                else {
                    leftPaneCollapse["isLeftPaneCollapsed"] = this.state.isLeftPaneCollapsed;
                    pagePreference["skillDetailedView"] = leftPaneCollapse;
                    existingPreference[dbPointer][userId] = pagePreference;
                }
            }
            else {
                leftPaneCollapse["isLeftPaneCollapsed"] = this.state.isLeftPaneCollapsed;
                pagePreference["skillDetailedView"] = leftPaneCollapse;
                userPreference[userId] = pagePreference;
                existingPreference[dbPointer] = userPreference;
            }
            localStorage.setItem("skilltronPreferences", JSON.stringify(existingPreference));
        }
        else {
            existingPreference = {};
            leftPaneCollapse["isLeftPaneCollapsed"] = me.state.isLeftPaneCollapsed;
            pagePreference["skillDetailedView"] = leftPaneCollapse;
            userPreference[userId] = pagePreference;
            existingPreference[dbPointer] = (userPreference);
            localStorage.setItem("skilltronPreferences", JSON.stringify(existingPreference));
        }

    },

    isLeftPanelClosed: function () {
        var existingPreference = localStorage.getItem("skilltronPreferences");
        var dbPointer = this.props.user.dbPointer;
        var userId = this.props.user.userId;
        if (existingPreference === null) {
            return false;
        }
        else {
            existingPreference = JSON.parse(JSON.parse(JSON.stringify(existingPreference)));
            if (typeof existingPreference[dbPointer] === 'undefined') {
                return false;
            }
            else {
                if (typeof existingPreference[dbPointer][userId] == 'undefined') {
                    return false;
                }
                else {
                    return existingPreference[dbPointer][userId]["skillDetailedView"]["isLeftPaneCollapsed"]
                }
            }
        }
    },

    backToSkills: function () {
        //var url = this.props.user.getStartPageForUser(this.props.userContext);
        //Skilltron.app.AppHelper.navigateToUrl(url);

        var programIdToNavigate = Skilltron.model.User.isLearner(this.props.userContext) ? 0 : this.state.programId;
        var landingUrl = this.props.user.getProgramLandingPageUrl(programIdToNavigate);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);

        // Skilltron.app.AppHelper.navigateToUrl("/programs/{0}".format(this.state.programId));
    },

    proceedToAddUsersUnderSkillRole: function (e,selectedSkillRoleName) {
        e.stopPropagation();
        var chosenSkillRole = this.state.allSkillRoles.find(function (s) {
            return s.roleName === selectedSkillRoleName;
        });
        if (chosenSkillRole) {
            this.setState({
                viewState: 2,
                selectedSkillRoleForUserAddition: chosenSkillRole
            },function(){
                this.closeUsersUnderRole();
            });
        }
    },

    getUserListWidget: function () {
        var getSkillParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillRole/{0}/{1}"
                .format(this.props.skillId, this.state.selectedSkillRoleForUserAddition.roleName)),
            parameterString: JSON.stringify([])
        });

        var managerColumns = this.props.user.managerTypeDefinitions.map(function (managerType) {
            return {
                key: managerType.managerTypeId,
                name: managerType.managerTypeName,
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: true,
                type: 4
            }
        }, this);

        var columns = Skilltron.model.User.getUserSearchWidgetConfig().concat(managerColumns);

        var key = "{0}{1}".format(this.props.skillId, this.state.selectedSkillRoleForUserAddition.roleName);
        return (<SkilltronUI.util.UserSelectionWidget key={this.state.selectedSkillRoleForUserAddition.roleName}
                                                      proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                      onProcessSelection={this.saveNewLearners}
                                                      onCancel={this.backToListing}
                                                      user={this.props.user}
                                                      extraQueryParams={{
                                                          restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                          skillFilterInfo: {
                                                              skillId: this.props.skillId,
                                                              skillRoleName: this.state.selectedSkillRoleForUserAddition.roleName
                                                          }
                                                      }} />);
    },

    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    saveNewLearners: function (selectedLearners) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.addLearners.saveInProgress", null, selectedLearners.length)
                .format(selectedLearners.length)
        });

        var me = this,
            newLearnerIds = selectedLearners.map(function (learner) {
                return parseInt(learner.userId);
            });
        var learnersToAdd = {
            skillId: this.props.skillId,
            learnerIds: newLearnerIds,
            userContext: this.state.selectedSkillRoleForUserAddition.contextId,
            isSkillDrivenEnrolment: false,
            userRoleName: this.state.selectedSkillRoleForUserAddition.roleName
        };

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapUserstoSkill"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                var userRoleGroup = me.state.userRoleGroup;
                var allSkillRoles = me.state.allSkillRoles;
                var roleUsers = userRoleGroup.find(function(role){
                    return role.category === me.state.selectedSkillRoleForUserAddition.roleName;
                });
                if(roleUsers) {
                    userRoleGroup.forEach(function (role) {
                        if (role.category === me.state.selectedSkillRoleForUserAddition.roleName) {
                            role.users = role.users.concat(selectedLearners);
                            allSkillRoles.forEach(function (rol) {
                                if (rol.roleName === me.state.selectedSkillRoleForUserAddition.roleName) {
                                    rol.userCount = role.users.length;
                                }
                            });
                        }
                    });
                }
                else {
                    allSkillRoles.forEach(function (role) {
                        if (role.roleName === me.state.selectedSkillRoleForUserAddition.roleName) {
                            role.userCount = role.userCount + selectedLearners.length;
                        }
                    });
                }
                me.setState({
                    viewState: 1,
                    selectedSkillRoleForUserAddition: null,
                    allSkillRoles:allSkillRoles,
                    userRoleGroup:userRoleGroup
                });
            }
        });
        saveNewLearnersOperation.submitRequest();
    },

    backToListing: function () {
        this.setState({
            viewState: 1,
            selectedSkillRoleForUserAddition: null
        });
    },

    handleScrollOnMobileUI: function (e) { // For achieving a fixed height on top part of UI upon scrolling
        /*if (e.target.scrollTop >= 150 && this.state.scrollFixTopCss != 'fixed-top') {
         this.setState({
         scrollFixTopCss: 'fixed-top'
         });
         } else if (e.target.scrollTop < 150 && this.state.scrollFixTopCss != '') {
         this.setState({
         scrollFixTopCss: ''
         });
         } */
        var height = 200;
        if (e.target.scrollTop > 200 && this.state.fixedTopBarOpacity != 1) {
            this.setState({
                fixedTopBarOpacity: 1
            });
        } else {
            var opacity = (e.target.scrollTop / height);
            this.setState({
                fixedTopBarOpacity: opacity
            });

        }
    },

    unmapUserFromSkill: function (user) {
        this.setState({
            currentDeletingItem: user
        });

        var me = this;
        var removeUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/unmapParticipantFromSkill/{0}/{1}/{2}"
                .format(this.props.skillId, user.userId, this.state.currentRole)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents:true,
            callback: function (data) {
                var result = JSON.parse(data);
                if (result) {
                    var usersUnderRole = me.state.usersUnderRole;
                    var allSkillRoles = me.state.allSkillRoles;

                    var unmappedUser = usersUnderRole.findAndRemove(function (cUser) {
                        return cUser.userId === user.userId;
                    });

                    allSkillRoles.forEach(function (role) {
                        if(role.roleName === me.state.currentRole) {
                            role.userCount = usersUnderRole.length;
                        }
                    });
                    var showUsersUnderRole = me.state.showUsersUnderRole;
                    if(usersUnderRole.length === 0){
                        showUsersUnderRole = false;
                    }
                    me.setState({
                        currentDeletingItem: null,
                        usersUnderRole:usersUnderRole,
                        allSkillRoles:allSkillRoles,
                        showUsersUnderRole: showUsersUnderRole
                    });
                }
            }
        });
        removeUserOperation.submitRequest({
            errorHandler:function (statusCode, statusText,responseMessage) {
                var errorMessage = JSON.parse(responseMessage);
                if(errorMessage && errorMessage.errorCode.toLowerCase() == "presenter_user_detected"){
                    me.setState({
                        currentDeletingItem: null
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("skillsView.errorMessage.presenterUser")
                        });
                    });
                }
            }
        });
    },

    showUserProfile: function (user) {
        if (user.profileDocumentLink) {
            var isFileUrl = Skilltron.app.SimpleFileHelper.isFileUrl(user.profileUrl);
            if (!isFileUrl) {
                window.open(user.profileUrl);
            } else {
                this.setState({
                    profileDocumentLink: user.profileDocumentLink,
                    viewState: 3
                });
            }
        } else if (this.state.profileDocumentLink) {
            this.setState({
                profileDocumentLink: "",
                viewState: 1
            });
        }
    },

    closeUserProfile: function () {
        this.setState({
            profileDocumentLink: "",
            viewState: 1
        });
    },

    displayUsersUnderRole: function () {
        var toRender = "";

        if (this.state.showUsersUnderRole) {
            var itemsToRender = [];
            var canManageUsers = (this.props.user.skillPermissions !== null && this.props.user.canManageSkillUsers());
            var isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
            itemsToRender.push(<SkilltronUI.util.UserListingWidget key={"list " + this.state.currentRole} userList={this.state.usersUnderRole}
                                                                   userDeleteHandler={this.unmapUserFromSkill}
                                                                   userSelectHandler={this.showUserProfile}
                                                                   canDeleteUser={isSkillMaster && canManageUsers}
                                                                   currentDeletingItem={this.state.currentDeletingItem}
                                                                   canSelectUser={true}
                                                                   user={this.props.user}
                                                                   isLoadMoreNeeded={true}
                                                                   isSearchNeeded={false} />);
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="users-under-role ">
                    <div className="users-under-role-ctr">
                        <div className="users-under-role-header">
                            <div className={"header-text"}>
                                {"{0} users - {1}".format(S.getLocaleText("common.skill"), this.state.currentRole)}
                            </div>
                            <AppButton clickHandler={this.closeUsersUnderRole} buttonIconCls="icon-close-delete"
                                       buttonCls="overlay-close"/>
                        </div>
                        <div key={1} className="user-role-group">
                            {itemsToRender}
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    closeUsersUnderRole:function(){
        this.setState({
            usersUnderRole:[],
            currentRole:"",
            fetchingUserFor:"",
            showUsersUnderRole:false
        });
    }
});
