const { default: BetaTag } = require("../../../components/BetaTag");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
var skillRolesData = [];
const ViewStateEnum = Object.freeze({
    CREATE_ROLE: 1,
    ROLE_LEVEL_LISTING: 2
});

SkilltronUI.view.admin.AppLevelRoleManipulationScreen = React.createClass({
    propsTypes: {
        user:React.PropTypes.object,
        roleObject: React.PropTypes.object.isRequired,
        allRoleNames: React.PropTypes.array,
        onCancel: React.PropTypes.func,
        onDone: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onDone: Utils.emptyFn,
            allRoleNames: []
        }

    },

    getInitialState: function () {
        return {
            viewState: ViewStateEnum.CREATE_ROLE, // 1 - Create Role , 2 - Back to role level listing
            saveCompletionResult: null,
            categorizedPermissions: [],
            roleName: this.props.roleObject.roleName,
            permissions: [],
            checked: false     // Used for edit permissions validation
        };
    },

    componentDidMount: function () {
        var traversedContextNames = {};

        this.props.roleObject.permissions.forEach (function (permission) {
            /*if (!traversedContextNames[permission.contextName]) {
             traversedContextNames[permission.contextName] = [];
             skillRolesData.push({
             contextName: permission.contextName,
             permissions: traversedContextNames[permission.contextName]
             });
             }
             traversedContextNames[permission.contextName].push(permission);*/

            if (permission.checked === undefined) {
                permission.checked = false;  // Set permission checkbox value to false
            }
            permission.disabled = false; // Set permission checkbox disabled to false

            var element = skillRolesData.find(function (entry) {
                return entry.contextName === permission.contextName;
            });
            if (!element) {
                skillRolesData.push({
                    contextName: permission.contextName,
                    contextId: parseInt(Math.random() * 100000),
                    associatedContextId: permission.context,
                    checkedCount: 0,
                    permissions: [permission]
                });
            } else {
                element.permissions.push(permission);
            }
        });


        // var allEnabled = true;
        // For each item in skillRolesData
        // count teh number of permissions in item.permissions, with checked = true
        // if count > 0, update the count in item.checkedCount, set allEnabled = false

        var allEnabled = true;
        skillRolesData.forEach(function (data) {
            data.permissions.forEach (function (permission) {
                if (permission.checked) {
                    data.checkedCount++;
                    allEnabled = false;
                }
            });
        });

        // if (allEnabled !== true)
        // For each item in skillRolesData,
        // if item.checkedCount === 0, set permission.disabled = true, for each permission
        if (allEnabled !== true) {
            skillRolesData.forEach(function (data) {
                if (data.checkedCount === 0) {
                    data.permissions.forEach (function (permission) {
                        permission.disabled = true;
                    });
                }
            });
        }

        skillRolesData.forEach(function(data) {
            var parentChecks = {
                addModule: false,
                addBatch: false,
                deliver: false
            };
            var dependentPermissions = {};
            
            data.permissions.forEach(function(permission) {
                switch(permission.permissionId) {
                    case Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES:
                        if (permission.checked) parentChecks.addModule = true;
                        break;
                    case Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES:
                        if (permission.checked) parentChecks.addBatch = true;
                        break;
                    case Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_CLASSROOM_MODULES:
                        if (permission.checked) parentChecks.deliver = true;
                        break;
                    case Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION:
                        dependentPermissions.manage = permission;
                        break;
                    case Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES:
                        dependentPermissions.delete = permission;
                        break;
                }
            });
            
            if (dependentPermissions.manage) {
                dependentPermissions.manage.disabled = !(parentChecks.addModule || parentChecks.addBatch || parentChecks.deliver);
            }
            if (dependentPermissions.delete) {
                dependentPermissions.delete.disabled = !(parentChecks.addModule || parentChecks.addBatch);
            }
        });
        this.disableLiveModule();

        this.setState({
            loadingState: skillRolesData.length === 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            categorizedPermissions: skillRolesData
        });

    },
    componentWillUnmount: function() {
        skillRolesData = [];
    },

    isPermissionRelatedToLiveModule: function (permission) {
        var liveModulePermissions = [
            Skilltron.model.CorpUser.SkillLevelPermissions.SCHEDULE_LIVE_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_LIVE_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.MODERATE_LIVE_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.VIEW_LIVE_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.LEARNER_DELIVER_LIVE_MODULES
        ]
        return liveModulePermissions.contains(permission.permissionId);
    },

    render: function () {
        var me = this, buttons = [], isCreation = !this.props.roleObject.roleName;
        var roleNameField, iconCls = "", ctrCls = "", invalidUserMessage = "";

        if (isCreation) {
            if (!this.state.roleName) {
                iconCls = "icon-xxx"; // Random icon cls to display empty icon
            } else if (this.props.allRoleNames.contains(me.state.roleName.toLowerCase())) {
                iconCls = "icon-alert";
                ctrCls = this.props.allRoleNames.contains(me.state.roleName.toLowerCase()) ? "invalid-role" : "";
                invalidUserMessage = S.getLocaleText("admin.common.alreadyExists").format(this.state.roleName);
            } else {
                iconCls = "icon-correct";
            }

            roleNameField =
                <SkilltronUI.util.InputWithIcon ctrCls={ctrCls}
                                                iconCls={iconCls}
                                                value={this.state.roleName}
                                                onChange={this.updateRoleName}
                                                placeholder={S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.newRoleInputPlaceholder")}/>;
        } else {
            if (!this.props.roleObject.roleName) {
                iconCls = "icon-xxx"; // Random icon cls to display empty icon
            } else if (this.props.roleObject.roleName === this.state.roleName) {
                iconCls = "icon-xxx"; // Random icon cls to display empty icon
            } else if (this.props.allRoleNames.contains(me.state.roleName.toLowerCase())) {
                iconCls = "icon-alert";
                ctrCls = this.props.allRoleNames.contains(me.state.roleName.toLowerCase()) ? "invalid-role" : "";
                invalidUserMessage = S.getLocaleText("admin.common.alreadyExists").format(this.state.roleName);
            } else {
                iconCls = "icon-correct";
            }

            roleNameField =
                <SkilltronUI.util.InputWithIcon ctrCls={ctrCls}
                                                iconCls={iconCls}
                                                value={this.state.roleName}
                                                onChange={this.updateRoleName}
                                                placeholder={S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.editRoleInputPlaceholder")}/>;

        }

        if (this.state.viewState === ViewStateEnum.ROLE_LEVEL_LISTING) {
            buttons.push(
                <AppButton buttonLabel={"common.doneButton"} buttonIconCls="icon-okay" clickHandler={this.signalSaveCompletion}
                           key={1}/>);
        } else {
            buttons.push(
                <AppButton buttonLabel={"common.cancelButton"} buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.props.onCancel} key={2}/>);
            if (!isCreation) {
                buttons.push(
                    <AppButton buttonLabel={"common.saveButton"} buttonCls="action" buttonIconCls="icon-save"
                               clickHandler={this.saveRole} disabled={!this.canSaveRole()} key={3}/>);
            } else {
                buttons.push(
                    <AppButton buttonLabel={"common.createButton"} buttonCls="action" buttonIconCls="icon-add"
                               clickHandler={this.saveRole} disabled={!this.canSaveRole()} key={4}/>);
            }
        }

        var toRender = [];

        this.state.categorizedPermissions.forEach(function (categorizedPermission,index) {
            toRender.push(
                <div className="category-name input-label-item" key={categorizedPermission.contextId}>
                    {Skilltron.app.TerminologyHelper.curateTerms(categorizedPermission.contextName)}
                </div>);
            var subCategorizedPermissionObject=this.getSubCategoryAndPermissions(categorizedPermission.permissions);
            var subCategories=subCategorizedPermissionObject.subCategories;
            var subPermissions=subCategorizedPermissionObject.subCategorizedPermissions;
            toRender.push(this.renderPermissionsSubCategoryWise(subCategories,subPermissions,index));

        },this);

        var formHeading = isCreation ? S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.createNewRole") :
            S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.editRole").format(this.props.roleObject.roleName);

        var cls = "col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 " +
            "data-input-form app-level-roles-config-form";

        return (
            <div className={cls}>
            <Scrollbars>
                <div className="text-center form-heading">{formHeading}</div>
                <div className="input-item">
                    <SkilltronUI.util.RequiredField ctrCls="half-width" invalidMessage={invalidUserMessage} labelItem={S.getLocaleText("admin.appLevelRoles.rolesView.roleNameColumnHeading")}>
                        {roleNameField}
                    </SkilltronUI.util.RequiredField>
                </div>
                <div className="app-level-roles-list-selector app-level-role-list">
                    {toRender}
                </div>
                <div className="button-container text-center">{buttons}</div>
            </Scrollbars>
            </div>
        );
    },

    renderPermissionsSubCategoryWise:function(subCategories,permissions,key){
        var toRender=[];
        var me = this;
        //Hiding sub category name when there is only one and does not belong to terminologies.
        subCategoryHeaderClass= subCategories.length===1 && subCategories[0]==="Others" ? "hidden":"";
        subCategories.forEach(function (subCategory, index) {
            var toPush = (
                <div className="sub-category" key={index}>
                    <div className={"sub-category-header {0}".format(subCategoryHeaderClass)}>
                        {Skilltron.app.TerminologyHelper.curateTerms(subCategory)}
                        {me.renderTooltip(subCategory)}
                    </div>
                    <div className="sub-category-items">
                        {this.getSubCategoryItems(subCategory, permissions)}
                    </div>
                </div>
            );

            toRender.push(toPush);
        }, this);
        return (
            <div className="sub-categorized-permissions" key={key}>
                {toRender}
            </div>
        )
    },

    renderTooltip: function (subCategory) {
        if (Skilltron.app.TerminologyHelper.curateTerms(subCategory) === Skilltron.app.TerminologyHelper.curateTerms("{term_classroom_module_*}")) {
            return (
                <SkilltronUI.util.Tooltip
                    ctrCls="classroom-main-btn tooltip-dark"
                    message={S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.classroomModuleCategoryInfoText")}
                    position={Skilltron.model.PositionTypes.RIGHT}
                >
                    <AppIcon iconCls="icon-info" ctrCls="app-tip" />
                </SkilltronUI.util.Tooltip>
            )
        }
        return null;
    },

    getSubCategoryItems:function(subCategory,permissions){
        var toRender=[];
        permissions.forEach(function(permission){
            if(permission.subCategory===subCategory){
                toRender.push(
                    <SkilltronUI.view.admin.RolePermissionsItem permission={permission.permission}
                                                                key={permission.permission.permissionId}
                                                                user={this.props.user}
                                                                onPermissionCheck={this.checkAndChangeState}
                                                                allRoleNames={this.props.allRoleNames}
                                                                onMetaDataChange={this.changeMetaData}/>
                );
            }
        },this)

        return toRender;
    },

    changeMetaData: function (permissionId, metaData) {
        var categorizedPermissions = this.state.categorizedPermissions;
        var permissionWhichUserChanged = this.props.roleObject.permissions.find(function (p) {
            return p.permissionId === permissionId;
        });

        var associatedContextName = permissionWhichUserChanged.contextName;

        var associatedContextCategory = categorizedPermissions.find(function (categorizedPermission) {
            return associatedContextName === categorizedPermission.contextName;
        });
        associatedContextCategory.permissions.forEach(function (permission) {
            if (permission.permissionId === permissionId) {
                permission.permissionMetaData = metaData;
            }
        });
        this.setState({
            categorizedPermissions: categorizedPermissions,
            checked: true
        });
    },

    checkAndChangeState:function(permissionChecked,permissionId){
        if(permissionId===Skilltron.model.CorpUser.SkillLevelPermissions.PUBLISH_SELFPACED_MODULES){ //Checking view program materials, when published program materials is checked
            this.changeCheckState(permissionChecked,permissionId);
            this.changeCheckState(permissionChecked,Skilltron.model.CorpUser.SkillLevelPermissions.VIEW_SELFPACED_MODULES);
            if(permissionChecked){
                this.setDisabled(Skilltron.model.CorpUser.SkillLevelPermissions.VIEW_SELFPACED_MODULES,true);
            }else{
                this.setDisabled(Skilltron.model.CorpUser.SkillLevelPermissions.VIEW_SELFPACED_MODULES,false);
            }
        }else if(permissionId===Skilltron.model.CorpUser.SkillLevelPermissions.VIEW_SELFPACED_MODULES){
            if(this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.PUBLISH_SELFPACED_MODULES)){
                return;
            }else{
                this.changeCheckState(permissionChecked,permissionId);
            }
        }
        else if (this.isClassroomModuleParentPermission(permissionId)) {
            this.handleClassroomModulePermissions(permissionChecked, permissionId);
        }
        else{
            this.changeCheckState(permissionChecked,permissionId);
        }
    },

    setDisabled:function(permissionId,isDisabled){
        var associatedContextCategory=this.getPermissionContext(permissionId);
        var permissionToSet=associatedContextCategory.permissions.find(function(permission){
            return permission.permissionId===permissionId
        });
        permissionToSet.disabled=isDisabled;
        this.setState({});
    },

    isPermissionSelected:function(permissionId){
        var isSelected=false,permissionToCheck=null;

        var associatedContextCategory=this.getPermissionContext(permissionId);

        permissionToCheck=associatedContextCategory.permissions.find(function(permission){
            return permission.permissionId===permissionId
        });

        if(permissionToCheck && permissionToCheck.checked){
            isSelected=true;
        }
        return isSelected;
    },

    getPermissionContext:function(permissionId){
        // Find the category where permission is checked or unchecked
        var permissionWhichUserChanged = this.props.roleObject.permissions.find(function (p) {
            return p.permissionId === permissionId;
        });

        var associatedContextName = permissionWhichUserChanged.contextName;

        var associatedContextCategory = this.state.categorizedPermissions.find(function (categorizedPermission) {
            return associatedContextName === categorizedPermission.contextName;
        });

        return associatedContextCategory;
    },
    disableLiveModule: function()
    {
        const me=this;
        if (!me.props.user.isLiveFeatureEnabled()) {
            skillRolesData.forEach(function (data) {
                data.permissions.forEach (function (permission) {
                    if (me.isPermissionRelatedToLiveModule(permission)) {
                        permission.disabled = true;
                    }
                }, me);
            }, me);
        }
    },
    changeCheckState: function (permissionChecked, permissionId) {
        const me=this;
        var categorizedPermissions = this.state.categorizedPermissions;

        var associatedContextCategory = this.getPermissionContext(permissionId);

        if (permissionChecked) {
            associatedContextCategory.checkedCount++;

            categorizedPermissions.forEach(function (categorizedPermission) {
                categorizedPermission.permissions.forEach(function (permission) {
                    if (permission.permissionId == permissionId) {
                        permission.checked = permissionChecked;
                    }
                    if (associatedContextCategory.contextName !== categorizedPermission.contextName) {
                        permission.disabled = true;
                    }
                });
            });
        } else {
            associatedContextCategory.checkedCount--;

            categorizedPermissions.forEach(function (categorizedPermission) {
                categorizedPermission.permissions.forEach(function (permission) {
                    if (permission.permissionId == permissionId) {
                        permission.checked = permissionChecked;
                    }
                    if(associatedContextCategory.checkedCount==0)
                    {
                        me.disableLiveModule();
                    }
                    if (associatedContextCategory.checkedCount > 0) {
                        me.disableLiveModule();
                        if (associatedContextCategory.contextName !== categorizedPermission.contextName) {
                            permission.disabled = true;
                        }
                    } else {
                        if (associatedContextCategory.contextName !== categorizedPermission.contextName) {
                            permission.disabled = false;
                        }
                    }
                });
            });
        }

        this.setState({
            categorizedPermissions: categorizedPermissions,
            checked: true       // Listening the checked & unchecked state in edit screen
        });
    },

    updateRoleName: function (roleName) {
        this.setState({
            roleName: roleName
        });
    },

    saveRole: function () {
        var isCreation = !this.props.roleObject.roleName,
            maskingText = isCreation ? S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.createInProgress") : S.getLocaleText("admin.appLevelRoles.roleManipulationScreen.updateInProgress");

        Skilltron.app.AppHelper.showLoadingMask({text: maskingText});

        var me = this, dataToSave = this.getRoleAndPermissionsForSave();
        var saveRoleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveRoleAndPermissions"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                if (result) {
                    me.setState({
                        viewState: ViewStateEnum.ROLE_LEVEL_LISTING,
                        saveCompletionResult: {isCreation: isCreation, updatedRole: dataToSave}
                    });
                }
            }
        });
        saveRoleOperation.submitRequest();
    },

    canSaveRole: function () {
        var isChecked = false;

        this.state.categorizedPermissions.forEach(function (data) {
            if (data.checkedCount > 0) {
                data.permissions.forEach(function (permission) {
                    if (permission.checked) {
                        isChecked = true;
                    }
                });
            }
        });

        if (this.state.roleName.length > 0) {
            if (this.props.roleObject.roleName === this.state.roleName) {
                if (this.state.checked) {
                    return isChecked;
                }
                return isChecked = false;
            } else {
                return !this.props.allRoleNames.contains(this.state.roleName.toLowerCase()) && isChecked;
            }

        } else {
            return isChecked = false;
        }

    },

    getRoleAndPermissionsForSave: function () {
        var data = {};
        data.oldRoleName = this.props.roleObject.roleName;
        data.roleName = this.state.roleName.trim();
        data.permissions = [];
        this.state.categorizedPermissions.forEach(function (categorizedPermission) {
            if (categorizedPermission.checkedCount > 0) {
                categorizedPermission.permissions.forEach(function (permission) {
                    var permissionObj = {};
                    if (permission.checked) {
                        permissionObj.permissionId = permission.permissionId;
                        permissionObj.permissionName = permission.permissionName;
                        permissionObj.level = permission.level;
                        permissionObj.clientSegment = permission.clientSegment;
                        permissionObj.context = permission.context;
                        permissionObj.contextName = permission.contextName;
                        permissionObj.permissionMetaData = permission.permissionMetaData;
                        data.permissions.push(permissionObj);
                    }
                });
            }
        });

        // The contextName property on any of the permissions (checked by the user) is the value of the
        // associatedContextName property.
        if (data.permissions.length > 0) {
            data.associatedContextName = data.permissions[0].contextName;
        }
        return data;
    },

    signalSaveCompletion: function () {
        var result = this.state.saveCompletionResult;
        this.props.onDone(result.updatedRole);
    },

    getSubCategoryAndPermissions:function(permissions) {
        var subCategorizedPermissions=[]; // { subCategory : , permission :}
        var subCategories=[];

        permissions.forEach(function(permission){
            var subCategory=this.getCategoryTerm(permission.permissionName);
            if(!subCategories.includes(subCategory)){
                subCategories.push(subCategory);
            }
            subCategorizedPermissions.push({subCategory: subCategory,permission:permission});

        },this);
        subCategorizedPermissions.sort(function(a,b){
            if(a.subCategory==="Others" || b.subCategory==="Others"){
                return 1;
            }else{
                return 0;
            }
        });
        return {
            subCategories:subCategories,
            subCategorizedPermissions:subCategorizedPermissions
        };
    },

    getCategoryTerm:function(string){
        var regExp=new RegExp("(\{term_)+.*\}","gi");
        var result=string.match(regExp);
         if(result){
            return Skilltron.app.TerminologyHelper.curateTerms(
                 Skilltron.app.TerminologyHelper.replaceToConditionalTerms(result[0])
                );
         }else{
             return "Others";
         }
    },

    isClassroomModuleParentPermission: function(permissionId) {
        const additionalILTChecks = [
            Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_CLASSROOM_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES
        ];
        return additionalILTChecks.includes(permissionId);
    },
    
    handleClassroomModulePermissions: function(permissionChecked, permissionId) {
        this.changeCheckState(permissionChecked, permissionId);
        
        if (permissionChecked) {
            this.setDisabled(Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION, false);
            this.changeCheckState(true, Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION);
            
            if (permissionId === Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES || 
                permissionId === Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES) {
                this.setDisabled(Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES, false);
                this.changeCheckState(true, Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES);
            }
        } else {
            if (!this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES) && 
                !this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES) && 
                !this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_CLASSROOM_MODULES)) {
                if (this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION)) {
                    this.changeCheckState(false, Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION);
                }
                this.setDisabled(Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION, true);
            }
            
            if (!this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES) && 
                !this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES)) {
                if (this.isPermissionSelected(Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES)) {
                    this.changeCheckState(false, Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES);
                }
                this.setDisabled(Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES, true);
            }
        }
    },
});
