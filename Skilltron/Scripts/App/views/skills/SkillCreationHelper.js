import {setRefreshProgram} from "../../redux/actions/program/ProgramActions";
import {connect} from "react-redux";
import {setRefreshSkill} from "../../redux/actions/skill/SkillActions";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skill");

const SkillCreationHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        skillData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        allSkillRoles: React.PropTypes.array,
        onCreate: React.PropTypes.func,
        programCategoryId: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            allSkillRoles: [],
            onCreate: Utils.emptyFn,
            programCategoryId: 0
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // can be 1: skill creation for Skilltron , 2: detailed skill addition for SPOC website
            skillData: this.props.skillData,
            allSkillRoles: [],
            skillRoleAlias: "",
            spocCreationCompleted: false,
            showSkilBuilder: false,
            textForRecommendations:this.props.skillData.name,
            disprzSkillDetails: null,
            showSkillMapperOptions: false,
            selectedMapperOption: 0,
            skillImageId: null,
        }
    },

    componentDidMount: function () {
        if (this.state.skillData.isNew()) {
            var me = this;
            me.getPermissionCollections();
            var getAllSkillRolesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillRoles/{0}"
                    .format(this.props.userContext)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var allSkillRoles = JSON.parse(data);
                    if (allSkillRoles.length > 0) {
                        me.setState({
                            allSkillRoles: allSkillRoles,
                            //selects the default role with the most permissions
                            skillRoleAlias: allSkillRoles.reduce(function(prev, current) {
                                return (prev.permissions.length > current.permissions.length ) ? prev : current
                            }).roleName
                        });
                    }
                }
            });
            getAllSkillRolesOperation.submitRequest();
        } else if(this.state.skillData.disprzSkillId > 0 && this.props.user.isSkillBuilderEnabled()) {
            this.getDisprzSkillDetail();
        }
    },

    getDisprzSkillDetail: function () {
        var me = this;
        var getDisprzSkillDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("/api/skills/mapping?offset=0&pageSize=20&clientSkillId={0}".format(this.state.skillData.skillId)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (data) {
                var response = JSON.parse(data);
                var skill =  response.skills && response.skills.length>0 ? response.skills[0]:{};
                me.setState({
                    disprzSkillDetails: skill
                })
            }
        });
        getDisprzSkillDetails.submitRequest();
    },

    render: function () {
        var ctrCls = this.props.ctrCls +
            " data-input-form skills-details-input-form";
        var centerAlignCls = "col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6";
        var skillDetailsSpocUrl = this.getSkillDetailsUrlForSpoc();
        if (skillDetailsSpocUrl) {
            ctrCls += " tabbed-view";
        }
        var skillRoleDropdownField = "", title = "", permissionCollection = "";
        var showSkillMapping = !this.props.user.isTrainerSkillsViewV2Enabled() && this.props.user.isSkillBuilderEnabled() && !this.props.skillData.isSkillMapped() && (( this.state.skillData.isNew() && this.props.programCategoryId > 0 ) || (!this.state.skillData.isNew() && this.state.skillData.programCategoryId > 0));
        if (this.state.skillData.isNew()) {
            title = S.getLocaleText("skillsView.creation.heading");

            var dropdownItems = this.state.allSkillRoles.map(function (dropdownItem, i) {
                return {value: dropdownItem.roleName, label: dropdownItem.roleName};
            });
            skillRoleDropdownField = (
                <div className="input-item">
                    <SkilltronUI.util.RequiredField ctrCls="half-width" labelItem={S.getLocaleText("skillsView.creation.roleSelectionText")}>
                         <SelectControl
                            name="form-field-name"
                            searchable={false}
                            clearable={false}
                            options={dropdownItems}
                            value={this.state.skillRoleAlias}
                            onChange={this.setSkillRole}
                         />
                    </SkilltronUI.util.RequiredField>
                </div>);

            permissionCollection = this.state.skillRoleAlias && this.state.groupedPermissions ? this.renderPermissionCollection() : "";
        } else {
            title = S.getLocaleText("skillsView.creation.updateSkillHeading");
        }
        var canCreate = ((this.state.skillData.isNameValid() && !this.state.skillData.imageUrl.startsWith("http") &&this.state.skillData.imageUrl.length > 0)
                        && (!this.state.skillData.isNew() || this.state.skillRoleAlias.length > 0));
        var saveBtnText = this.props.skillData.isNew() ? "common.createButton" : "common.saveButton";
        var cancelBtn = <SkilltronUI.util.BackNavigationControl ctrCls={"secondary-button"}
                                                                displayLabel={"common.cancelButton"}
                                                                displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                                                ref={"navBackButton"}/>;
        var saveBtn = <AppButton buttonLabel={saveBtnText}
                                 buttonCls="action text-uppercase"
                                 buttonIconCls={this.props.skillData.isNew() ? "icon-add" : "icon-save"}
                                 clickHandler={this.saveSkill} disabled={!canCreate}/>;
        if (this.state.spocCreationCompleted) {
            saveBtn = <AppButton buttonLabel={"common.doneButton"}
                                 buttonCls="action text-uppercase"
                                 buttonIconCls={"icon-okay"}
                                 clickHandler={this.props.onCancel}/>;
            title = S.getLocaleText("skillsView.creation.heading");
            cancelBtn = "";
        }
        var skillCreationForm = (
            <div className={"app-form-container"}>
                <div className={ctrCls}>
                    <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"} />
                    <div className={"form-heading top-heading {0}".format(centerAlignCls)}>{title}</div>
                    <div className={"skill-creation-form"}>
                        <Scrollbars>
                            <div className={centerAlignCls}>
                                <div className="input-item skill-name">
                                    <SkilltronUI.util.ExpandingTextArea rows="1" ctrCls={"input-item {0}".format(showSkillMapping ? "skill-mapper" : "")} onChange={this.onNameChange}
                                        placeholder={S.getLocaleText("skillsView.creation.skillNameFieldPlaceHolder")}
                                        labelItem={S.getLocaleText("skillsView.creation.skillNameField")}
                                        isRequired={true} value={this.state.skillData.name}
                                        onBlur={this.getRecommendedImages}
                                        focused={true} toShowCurrentLength={true} maxCharacter={75}/>
                                    {showSkillMapping ?
                                        <AppButton buttonLabel={S.getLocaleText("skillsView.creation.mapSkill")}
                                                   buttonCls="action text-uppercase skill-mapping-btn"
                                                   disabled={!this.state.skillData.name}
                                                   clickHandler={this.openSkillMapping}/>
                                        : ""}
                                </div>
                                {this.state.disprzSkillDetails ? <div className="input-item disprz-skill-name">
                                    <div className="input-label-item inline-block">{S.getLocaleText("skillsView.creation.associatedSkill")}</div>
                                    <input className="disprz-skill-input" disabled={true} value={this.state.disprzSkillDetails.disprzSkillName} />
                                    <AppButton buttonCls="session-edit-btn "
                                               buttonIconCls={"icon-edit"}
                                               clickHandler={this.openSkillMapperOptions}/>
                                        {this.state.showSkillMapperOptions ?<div className="mapper-select" onBlur={this.closeSkillMapperOptions}>
                                        <div className="mapper-option" onClick={this.setCuurentOption.bind(null,1)}>Manually</div>
                                        <div className="mapper-option" onClick={this.setCuurentOption.bind(null,2)}>AI Suggestion</div>
                                    </div> : ""}
                                </div>:""}

                                <div className="input-item">
                                    <div className="input-label-item">
                                        {S.getLocaleText("skillsView.creation.skillDescriptionField")}
                                    </div>
                                    <SkilltronUI.util.ExpandingTextArea rows="3" ctrCls="input-item description"
                                                                        onChange={this.onDescriptionChange}
                                                                        placeholder={S.getLocaleText("skillsView.creation.skillDescriptionFieldPlaceHolder")}
                                                                        isRequired={false} value={this.state.skillData.description}/>
                                </div>
                                <SkilltronUI.util.RequiredField ctrCls="input-item" labelItem={S.getLocaleText("skillsView.creation.skillImageField")}>
                                    <SkilltronUI.util.ImageSelectorAndCropper
                                        defaultImageUrl={this.state.skillData.imageUrl}
                                        label={S.getLocaleText("skillsView.creation.imageInputField")}
                                        allowedAspectRatio={(4 / 3)} onReady={this.setSkillImage}
                                        autoCropArea={1} onSelectionCancelled={this.removeSkillImage}
                                        includeRecommendations={true}
                                        defaultImages={Skilltron.model.CorpStockImages.Skills}
                                        textForRecommendations={this.state.textForRecommendations}
                                        onImageError={this.removeSkillImage} />
                                </SkilltronUI.util.RequiredField>
                                {skillRoleDropdownField}
                                {permissionCollection}
                            </div>
                        </Scrollbars>
                    </div>
                </div>
                <div className="button-container text-center">
                    {cancelBtn}
                    {saveBtn}
                </div>
                <SkilltronUI.util.ResumableJS ref={"skillCreationImageUpload"} onUploadComplete={this.proceedToSaveSkill} contextType={Skilltron.model.FileProcessing.FileContextTypes.SKILL_CREATION}></SkilltronUI.util.ResumableJS>
                {this.state.showSkilBuilder ? this.renderSkillBuilder()
                :""}
            </div>);

        return skillDetailsSpocUrl.length > 0 ? this.getTabbedView(skillCreationForm, skillDetailsSpocUrl) : skillCreationForm;
    },

    closeSkillMapperOptions: function () {
        this.setState({
            showSkillMapperOptions:false,
            selectedMapperOption:0
        })
    },

    setCuurentOption: function (option) {
        this.setState({
            showSkilBuilder:true,
            selectedMapperOption:option,
            showSkillMapperOptions: false
        })
    },

    openSkillMapperOptions: function () {
      this.setState({
          showSkillMapperOptions:true,
          selectedMapperOption:0
      })
    },

    reactToSkillBuilderMsgs: function (data) {
        data = data || {};
        switch (data.type) {
            case "admin-data-request":
                this.refs.skillBuilderAdmin.sendMessage({
                    type: "skill-builder-response",
                    msg: {
                        type: "skill-builder-response",
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: {userId: this.props.user.userId, dbPointer: this.props.user.dbPointer},
                        availableLanguages: this.props.user.getAllowedContentLanguages(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        skillOrientedLearningServiceAPIUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                        selectedSkillDescription: this.state.skillData.description
                    }
                });
                break;
            case "disprz-skill-update":
                var skill= this.state.skillData;
                skill.disprzSkillId =  data.disprzSkill ? JSON.parse(data.disprzSkill).disprzSkillId : null;
                this.setState({
                    skill:skill,
                    disprzSkillDetails: JSON.parse(data.disprzSkill),
                    showSkilBuilder: false
                })
                    break;
        }
    },

    renderSkillBuilder: function () {
        return <div className="corp-skill-builder" onClick={this.closeSkillMapping}>
                    <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"skillBuilderAdmin"}
                                                             onMessageReceive={this.reactToSkillBuilderMsgs}
                                                             pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/skill-builder/{0}/{1}/mapper/{2}".format(this.props.skillData.skillId,btoa(this.state.skillData.name),this.state.selectedMapperOption))}/>
                </div>
    },

    openSkillMapping: function () {
      this.setState({
          showSkilBuilder : true
      })
    },

    closeSkillMapping: function () {
        this.setState({
            showSkilBuilder : false
        })
    },

    renderPermissionCollection: function () {
        var me = this, toRender=[];
        var permissionIds = this.getPermissionIdsForChosenSkillRole();
        me.state.permissionCategories.forEach(function(permissionCategory){
                var list = (
                    <div className={"col-sm-4 permission-info-splitter"}>
                        <div className={"heading"}>{Skilltron.app.TerminologyHelper.curateTerms(permissionCategory)}</div>
                        <ul>{me.getpermissionCategoryItems(permissionCategory,me.state.groupedPermissions, permissionIds)}</ul>
                    </div>
                );
                toRender.push(list);
        }, this);
        return (
            <div className={"input-item permission-container"}>
                <div className={"row"}>
                    {toRender}
                </div>
            </div>
        )
    },

    getpermissionCategoryItems:function(permissionCategory, permissions, permissionIds){
        var toRender=[], ctrCls;
        permissions.forEach(function(permissionInfo){
            if(permissionInfo.permissionCategory===permissionCategory){
                ctrCls = permissionIds.contains(permissionInfo.permission.permissionId) ? "" : "inactive";
                toRender.push(
                    <li key={permissionInfo.permission.permissionId} className={ctrCls}>{Skilltron.app.TerminologyHelper.curateTerms(permissionInfo.permission.permissionName)}</li>
                );
            }
        },this);
        return toRender;
    },

    getPermissionCollections: function () {
        var me = this;
        var getAllRolesPermission = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getAllRolesAndPermissions"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var rolesPermissions = JSON.parse(data);
                me.setCategoryAndPermissions(rolesPermissions.permissionsList);
            }
        });
        getAllRolesPermission.submitRequest();
    },

    setCategoryAndPermissions:function(permissions) {
        var me = this;
        var groupedPermissions=[];
        var permissionCategories=[];
        permissions.forEach(function(permission){
            var permissionCategory = me.getCategoryTerm(permission.permissionName);
            if(!permissionCategories.includes(permissionCategory)){
                permissionCategories.push(permissionCategory);
            }
            if (permission.context === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                groupedPermissions.push({permissionCategory: permissionCategory, permission: permission});
            }

        },this);
        groupedPermissions.sort(function(a,b){
            if(a.permissionCategory==="Others" || b.permissionCategory==="Others"){
                return 1;
            }else{
                return 0;
            }
        });
        me.setState({
            permissionCategories: permissionCategories,
            groupedPermissions: groupedPermissions
        });
    },

    getCategoryTerm:function(string){
        var regExp = new RegExp("(\{term_)+.*?\}","gi");
        var result = string.match(regExp);
        if(result){
            return Skilltron.app.TerminologyHelper.curateTerms(result[0]);
        }else{
            return "Others";
        }
    },

    getTabbedView: function (skilltronSkillForm, skillDetailsSpocUrl) {
        var tabs = [
            {
                name: S.getLocaleText("skillsView.creation.tabs.basic"),
                data: 1,
                active: this.state.viewState === 1
            },
            {
                name: S.getLocaleText("skillsView.creation.tabs.detailed"),
                data: 2,
                disabled: this.state.skillData.isNew(),
                active: this.state.viewState === 2
            }
        ];

        var toRender = this.state.viewState === 1 ? skilltronSkillForm :
            (<div className="iframe-ctr">
                <iframe src={skillDetailsSpocUrl}></iframe>
            </div>);

        return (
            <div className="skill-creation-tabbed-view full-height">
                <TabbedComponent
                    ctrCls="landing-page-tab-switcher center-tab-switch new-tabs-container center-tab-switch"
                    tabs={tabs}
                    onTabSelection={this.changeViewState}/>
                {toRender}
            </div>);
    },

    changeViewState: function (tabNumber) {
        this.setState({
            viewState: tabNumber
        });
    },

    onNameChange: function (newText) {
        var skillData = this.state.skillData;
        skillData.setName(newText?.trim());
        this.setState({
            skillData: skillData
        });
    },

    onDescriptionChange: function (description) {
        var skillData = this.state.skillData;
        skillData.setDescription(description);
        this.setState({
            skillData: skillData
        });
    },

    setSkillImage: function (skillImageDataUrl, skillImageId = null) {
        var skillData = this.state.skillData;
        skillData.setImageUrl(skillImageDataUrl);
        this.setState({
            skillData: skillData,
            skillImageId: skillImageId
        });
    },

    removeSkillImage: function () {
        this.setSkillImage("");
    },

    setSkillRole: function (roleName) {
        this.setState({
            skillRoleAlias: roleName.label
        })
    },

    getPermissionIdsForChosenSkillRole: function () {
        var skillRoleInfo = this.state.allSkillRoles.find(function (skillRole) {
            return skillRole.roleName === this.state.skillRoleAlias;
        }, this);
        var permissionIds = skillRoleInfo.permissions.map(function (permission) {
            return permission.permissionId;
        });
        return permissionIds;
    },
    proceedToSaveSkill:function (uploadedDetails) {
        var me = this;
        me.props.setRefreshProgram({refreshProgram: true});
        me.props.setRefreshSkill({refreshSkill: true});
        if (this.props.skillData.isNew()) {
            var skillToCreate = Utils.extendIf({
                skillUserRoleName: this.state.skillRoleAlias,
                userContext: this.props.userContext,
                programId: this.props.programId
            }, this.state.skillData);
            skillToCreate.imageUrl =  uploadedDetails.url;

            var createModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/create"),
                parameterString: JSON.stringify(skillToCreate),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var skillId = JSON.parse(data);
                    me.state.skillData.setSkillId(skillId);
                    me.onCreate(me.state.skillData);
                }
            });
            createModuleOperation.submitRequest();
        } else {
            var skillToSave = Utils.extendIf({
                userContext: this.props.userContext,
                programId: this.props.programId
            }, this.state.skillData);
            skillToSave.imageUrl =  uploadedDetails.url;
            var saveModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/update"),
                parameterString: JSON.stringify(skillToSave),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var skillId = JSON.parse(data);
                    // me.state.skillData.setSkillId(skillId);
                    if (me.props.user.isCerebroSearchEnabled()){
                        me.backToNewSearchV2()
                    }else{
                        me.props.onCreate(me.state.skillData);
                    }
                }
            });
            saveModuleOperation.submitRequest();
        }
        this.state.skillImageId !== null && Skilltron.app.ImageServiceHelper.updateUnsplashImageTracker(this.state.skillImageId);
    },
    backToNewSearchV2: function () {
        this.refs.navBackButton.goBack(null, null, true);
    },
    saveSkill: function () {
        var msg = this.props.skillData.isNew() ? S.getLocaleText("skillsView.creation.creationInProgress") :
            S.getLocaleText("skillsView.creation.updateInProgress");
        Skilltron.app.AppHelper.showLoadingMask({text: msg});
        var imageFile = Skilltron.app.SimpleFileHelper.convertDataURLToFile(this.state.skillData.imageUrl);
        this.refs.skillCreationImageUpload.addFile(imageFile);
    },

    onCreate: function (skillData) {
        var skillDetailsSpocUrl = this.getSkillDetailsUrlForSpoc();
        if (skillDetailsSpocUrl.length > 0) {
            this.setState({
                spocCreationCompleted: true
            });
        }
        else {
            this.props.onCreate(skillData);
        }
    },

    getSkillDetailsUrlForSpoc: function () {
        var skillDetailsUrl = "";
        var spocConfigString = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.SPOC_CONFIG);
        if (spocConfigString && spocConfigString.length > 0) {
            var spocConfig = JSON.parse(spocConfigString);
            if (spocConfig && spocConfig.skillDetailsUrl) {
                skillDetailsUrl = spocConfig.skillDetailsUrl.format(this.state.skillData.skillId);
            }
        }
        return skillDetailsUrl;
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendations: this.state.skillData.name
        })
    }
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
})

SkilltronUI.view.skill.SkillCreationHelper = connect(null, mapDispatchToProps)(SkillCreationHelper);
