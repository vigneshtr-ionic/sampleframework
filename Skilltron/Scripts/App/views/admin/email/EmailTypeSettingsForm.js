Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EmailTypeSettingsForm = React.createClass({
    propTypes: {
        emailTypeId: React.PropTypes.number.isRequired,
        ctrCls: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        emailTypes: React.PropTypes.object,
        configData: React.PropTypes.object,
        onConfigChange: React.PropTypes.func,
        user:React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        this.SELECTION_TYPES={
            NOTHING:0,
            ALL:1,
            SPECIFIC:2
        };
        this.SEARCH_VERSIONS={
            OLD: 1,
            CEREBRO: 2
        }
        this.noOfModulesPerSet = 10;
        const initialModuleReminderConfig = this.getModuleReminderConfig();
        return {
            modulesSelected: [],
            enrollmentsSelected: [],
            frequenciesSelected: [],
            // dueType:1,
            // dueType2:1,
            // duePeriod:"",
            // duePeriod2:"", Commented state variables are required for emailtype id 31.
            managerTypesToCc: [],
            frequency: "everyday",
            frequencyWeekValue: [],
            frequencyMonthValue: [],
            toIncludeMandatoryModules: false,
            managerOptions: [],
            journeysToInclude: [],
            journeyEnrollmentType: [],
            toIncludeJourneyTypes: false,
            toIncludeJourneyEnrollmentTypes: false,
            specificJourneyIds: [],
            specificJourneyNames: [],
            selectedJourneys:[],
            toShowJourneySearch:false,
            showModuleSelector:false,
            viewSelectedModule:false,
            selectedModuleType:0,
            selectedModulesDetail:[],
            isLoadingMoreModule: false,
            moduleReminderConfig: initialModuleReminderConfig,
            moduleReminderConfigMirror: this.getModuleReminderConfig(initialModuleReminderConfig),
            inputSearchtext: "",
            modulesList: [],
            isSelectedJourneyReachedLimit: false,
            isMandatoryEnrollmentSelected: false,
            isSelfEnrollmentSelected: false
        };
    },

    getModuleReminderConfig(defaultData = null){
        const configData = this.props.configData;
        let moduleReminderConfig = {};
        if(defaultData){
            moduleReminderConfig={
                selfPacedModuleSelection: defaultData.selfPacedModuleSelection,
                iltModuleSelection: defaultData.iltModuleSelection,
                liveModuleSelection: defaultData.liveModuleSelection,
                selfPacedModules: [...defaultData.selfPacedModules],
                iltModules: [...defaultData.iltModules],
                liveModules: [...defaultData.liveModules]
            }
        }
        else{
            moduleReminderConfig.selfPacedModuleSelection=(configData.moduleTypes?.includes(Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) ?
                                                (configData.specificSelfpacedModules && configData.specificSelfpacedModules.length >0 ?
                                                   this.SELECTION_TYPES.SPECIFIC
                                                   : this.SELECTION_TYPES.ALL)
                                                : this.SELECTION_TYPES.NOTHING);
            moduleReminderConfig.iltModuleSelection=(configData.moduleTypes?.includes(Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) ?
                                            (configData.specificILTModules && configData.specificILTModules.length >0 ?
                                               this.SELECTION_TYPES.SPECIFIC
                                               : this.SELECTION_TYPES.ALL)
                                            : this.SELECTION_TYPES.NOTHING);
            moduleReminderConfig.liveModuleSelection=(configData.moduleTypes?.includes(Skilltron.model.skill.SkillModule.ModuleTypes.LIVE) ?
                                            (configData.specificLiveModules && configData.specificLiveModules.length >0 ?
                                               this.SELECTION_TYPES.SPECIFIC
                                               : this.SELECTION_TYPES.ALL)
                                            : this.SELECTION_TYPES.NOTHING);
            moduleReminderConfig.selfPacedModules=configData.specificSelfpacedModules ? configData.specificSelfpacedModules: [],
            moduleReminderConfig.iltModules=configData.specificILTModules ? configData.specificILTModules :[];
            moduleReminderConfig.liveModules=configData.specificLiveModules ? configData.specificLiveModules :[];
        }
        return moduleReminderConfig;
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCancel: Utils.emptyFn,
            emailTypes: {},
            configData: {},
            onConfigChange: Utils.emptyFn
        }

    },

    componentDidMount: function () {
        switch (this.props.emailTypeId)
        {
            case this.props.emailTypes.MODULE_SUMMARY:
                this.setEmailSettingsForSetFrequency(this.props.configData);
                this.getManagerTypeDefinitions();
            break;
            case this.props.emailTypes.LEARNER_RECOMMENDATION_EMAIL:
            case this.props.emailTypes.CONTENT_RETIREMENT_TRAINER:
            case this.props.emailTypes.CONTENT_RETIREMENT_ADMIN:
                this.setEmailSettingsForSetFrequency(this.props.configData);
            break;
            case this.props.emailTypes.PERIODIC_JOURNEY_SUMMARY:
                this.setEmailSettingsForSetFrequency(this.props.configData);
                this.getManagerTypeDefinitions();
                this.setState({
                    toIncludeJourneyTypes: true,
                    toIncludeJourneyEnrollmentTypes: true
                });
                break;
            case this.props.emailTypes.OJT_COMPLETION:
                this.getManagerTypeDefinitions();
                this.setState({
                    toIncludeEnrollmentTypes: false,
                    toIncludeModuleTypes: false,
                    toIncludeJourneyTypes: false,
                    toIncludeJourneyEnrollmentTypes: false,
                    managerTypesToCc: this.props.configData.managerTypesToCc || [],
                })
                break;
        }
        window.addEventListener('on-search', this.triggerNewSearch.bind(this));
        window.addEventListener('journeyContentHandler', this.handleModuleSelection.bind(this));
        window.addEventListener('searched-results', this.handleSearchedResults.bind(this));
        window.addEventListener('remove-card', this.handleRemoveContent.bind(this));

    },

    componentWillUnmount: function () {
        window.removeEventListener("on-search",this.triggerNewSearch.bind(this));
        window.removeEventListener("journeyContentHandler",this.handleModuleSelection.bind(this))
        window.removeEventListener('searched-results', this.handleSearchedResults.bind(this));
        window.removeEventListener('remove-card', this.handleRemoveContent.bind(this));
    },
    handleSearchedResults: function (e) {
        const mappedModules = (e.detail?.learningItemTrainer || []).map(item => ({
            moduleId: item.id,
            estimatedTime: item.duration,
            moduleImageUrl: item.imageUrl,
            moduleTypeImageUrl: item.providerImageUrl,
            name: item.title,
            moduleType: item.type
        }));
        this.setState({ modulesList: mappedModules });
    },

    triggerNewSearch: function (e) {
        this.setState({
            inputSearchtext: e.detail.term
        })
    },

    handleModuleSelection: function (e) {
        const moduleData = {
          moduleId: e.detail.id
        };
        this.onModuleSelection(moduleData);
     },

    handleRemoveContent: function (e) {
        const { detail } = e;
        this.onModuleRemove(parseInt(detail.id, 10));
    },

    getModuleForType: function (modules, type) {
        var foundModule = modules.find(function (module) {
            return module.moduleType === type;
        });

        return foundModule;
    },

    render: function () {
        if(this.state.showModuleSelector){
            return this.renderModuleSelector();
        }
        else if(this.state.viewSelectedModule){
            return this.viewSelectedModules();
        }
        else{
            var isRecommendationMailSettings = this.emailsNeedOnlySchedular.includes(this.props.emailTypeId);
            var emailSettingsForm = (
                <div className={"email-settings-form {0} {1}".format(
                    this.props.ctrCls,
                    isRecommendationMailSettings ? "recommendation-mail-settings" : ""
                )}>
                    <scrollbars>
                        <div className="top-header">
                            <div className="email-settings-title">{this.getFormTitle()}</div>
                        </div>
                        <div className="settings-content">
                            {this.renderCheckboxesForModuleTypes()}
                            {this.renderCheckboxesForJourneyTypes()}
                            {this.renderCheckboxesForJourneyEnrollmentTypes()}
                            {this.getSpecificJourneys()} 
                            {this.renderCheckboxesForEnrollmentTypes()}
                            {this.renderFrequencySettingsBasedOnEmailType()}
                            {this.renderCheckboxesForManager()}
                            <div className="settings-section buttons-container">
                                <AppButton buttonLabel={"common.cancelButton"} buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                                    clickHandler={this.props.onCancel} />
                                <AppButton buttonLabel={"common.saveButton"} buttonCls="action" buttonIconCls="icon-save"
                                    disabled={this.canDisableSaveSettings()}
                                    clickHandler={this.validateAndSaveEmailSettings} />
                            </div>
                        </div>  
                    </scrollbars>
                </div>
            );
            return emailSettingsForm;
        }

    },

    renderCheckboxesForEnrollmentTypes: function () {
        if (this.state.toIncludeEnrollmentTypes === false) { return (null); }
        var push = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH;
        var pull = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
        var enrollmentsStateVariable = 'enrollmentsSelected';
        return (
            <div className="settings-section checkbox-section enrollments-section">
                <div className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.enrollmentsToIncludeLabel")}</div>
                <div className="checkbox-container">
                    <div className='checkbox-item enrollment-item'>
                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(enrollmentsStateVariable, pull)}
                            onCheckboxChange={this.selectItems.bind(null, enrollmentsStateVariable, pull)} />
                        {S.getLocaleText("admin.emailCustomization.emailSettingsView.selfEnrolledModulesLabel")}
                    </div>
                    <div className='checkbox-item enrollment-item'>
                        <SkilltronUI.util.Checkbox checked={this.state.toIncludeMandatoryModules}
                            onCheckboxChange={this.toggleMandatoryModules} />
                        {S.getLocaleText("admin.emailCustomization.emailSettingsView.mandatoryModulesLabel")}
                    </div>
                </div>
            </div>
        );
    },

    renderCheckboxesForModuleTypes: function () {
        if (this.state.toIncludeModuleTypes === false) { return (null); }
        var moduleTypesAndNames = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
        var selfPaced = this.getModuleForType(moduleTypesAndNames, Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED);
        var classRoom = this.getModuleForType(moduleTypesAndNames, Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM);
        var liveModule = this.getModuleForType(moduleTypesAndNames, Skilltron.model.skill.SkillModule.ModuleTypes.LIVE);

        var modulesStateVariable = 'modulesSelected';
        const moduleReminderConfig = this.state.moduleReminderConfig;
        const chooseButton = (count,selectionType,moduleType) =>(
            <AppButton buttonCls="module-selection-btn"
                        buttonLabel={ count > 0?
                                        "{0} ({1})".format(S.getLocaleText("admin.emailCustomization.emailSettingsView.viewOrAddModules"),count) :
                                        S.getLocaleText("admin.emailCustomization.emailSettingsView.chooseModules")}
                        disabled={selectionType != this.SELECTION_TYPES.SPECIFIC}
                        clickHandler={()=>{
                            if(count > 0){
                                this.toggleViewSelectedModules(moduleType);
                            }
                            else{
                                this.toggleModuleSelector(moduleType);
                            }}}/>)
        const isSelfModuleSelected = this.state.modulesSelected.includes(Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED);
        const isILTModuleSelected = this.state.modulesSelected.includes(Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM);
        const isLiveModuleSelected = this.state.modulesSelected.includes(Skilltron.model.skill.SkillModule.ModuleTypes.LIVE);
        const options = [
                            {label:S.getLocaleText("admin.emailCustomization.emailSettingsView.selectAllLabel"),value:this.SELECTION_TYPES.ALL},
                            {label:S.getLocaleText("admin.emailCustomization.emailSettingsView.specificModulesLabel"),value:this.SELECTION_TYPES.SPECIFIC}
                        ];
        return (
            <div className="settings-section checkbox-section modules-section">
                <div className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.modulesToIncludeLabel")}</div>
                <div className="checkbox-container">
                    <div className="checkbox-section-container">
                        <div className='checkbox-item module-item'>
                            <SkilltronUI.util.Checkbox checked={this.isItemChecked(modulesStateVariable, selfPaced.moduleType)}
                                    onCheckboxChange={()=>this.setSelectedModules(selfPaced.moduleType)}/>
                            {"{0}".format(selfPaced.pluralTypeName)}
                        </div>
                        <SkilltronUI.util.RadioGroup
                            ctrCls="module-radio-group radio-group-readonly"
                            onChange={(value)=>{
                                if(isSelfModuleSelected){
                                    this.onSelectionTypeChange(value,Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED)}
                                }
                            }
                            value={moduleReminderConfig.selfPacedModuleSelection}
                            options={options}/>
                        {chooseButton(moduleReminderConfig.selfPacedModules.length,moduleReminderConfig.selfPacedModuleSelection,Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED)}

                    </div>
                    <div className="checkbox-section-container">
                        <div className='checkbox-item module-item'>
                            <SkilltronUI.util.Checkbox checked={this.isItemChecked(modulesStateVariable, classRoom.moduleType)}
                                onCheckboxChange={()=>this.setSelectedModules(classRoom.moduleType)} />
                            {"{0}".format(classRoom.pluralTypeName)}
                        </div>
                        <SkilltronUI.util.RadioGroup
                            ctrCls="module-radio-group"
                            onChange={(value)=>{
                                if(isILTModuleSelected){
                                    this.onSelectionTypeChange(value,Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM)}
                                }
                            }
                            value={moduleReminderConfig.iltModuleSelection}
                            options={options}/>
                        {chooseButton(moduleReminderConfig.iltModules.length,moduleReminderConfig.iltModuleSelection,Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM)}
                    </div>
                    <div className="checkbox-section-container">
                        <div className='checkbox-item module-item'>
                            <SkilltronUI.util.Checkbox checked={this.isItemChecked(modulesStateVariable, liveModule.moduleType)}
                                onCheckboxChange={()=>this.setSelectedModules(liveModule.moduleType)} />
                            {"{0}".format(liveModule.pluralTypeName)}
                        </div>
                        <SkilltronUI.util.RadioGroup
                            ctrCls="module-radio-group"
                            onChange={(value)=>{
                                if(isLiveModuleSelected){
                                    this.onSelectionTypeChange(value,Skilltron.model.skill.SkillModule.ModuleTypes.LIVE);
                                }
                            }}
                            value={moduleReminderConfig.liveModuleSelection}
                            options={options}/>
                        {chooseButton(moduleReminderConfig.liveModules.length,moduleReminderConfig.liveModuleSelection,Skilltron.model.skill.SkillModule.ModuleTypes.LIVE)}
                    </div>
                </div>
            </div>
        );
    },

    renderCheckboxesForJourneyEnrollmentTypes: function () {
        if (this.state.toIncludeJourneyEnrollmentTypes === false) { return (null); }

        var journeyStateVariable = 'journeyEnrollmentType';
        return (
            <div className="settings-section checkbox-section journey-section">
                <div className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.enrollmentToIncludeLabel")} :<span> *</span></div>
                <div className='checkbox-container'>
                    <div className='checkbox-item module-item'>
                    <SkilltronUI.util.Tooltip
                                position={Skilltron.model.PositionTypes.BOTTOM}
                                ctrCls={`enrollment-tooltip`}
                                hideTooltip={!this.state.isMandatoryEnrollmentSelected}
                                showTooltip = {this.state.isMandatoryEnrollmentSelected}
                                rawHtml = {this.renderSpecificJourneyToolTipContent(this.journeyEnrollmentType.MANDATORY_JOURNEY,journeyStateVariable)}
                                >

                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(journeyStateVariable, this.journeyEnrollmentType.MANDATORY_JOURNEY)}
                            onCheckboxChange={()=>{
                               this.handleSpecificJourneyEnrollments(this.journeyEnrollmentType.MANDATORY_JOURNEY,journeyStateVariable);
                            }}
                            checkBoxLabel = {S.getLocaleText("admin.emailCustomization.emailSettingsView.mandatoryJourneyLabel")}
                        />

                    </SkilltronUI.util.Tooltip>
                    </div>
                    <div className='checkbox-item module-item'>
                    <SkilltronUI.util.Tooltip
                                position={Skilltron.model.PositionTypes.BOTTOM}
                                ctrCls={`enrollment-tooltip`}
                                hideTooltip={!this.state.isSelfEnrollmentSelected}
                                showTooltip = {this.state.isSelfEnrollmentSelected}
                                rawHtml = {this.renderSpecificJourneyToolTipContent(this.journeyEnrollmentType.SELF_ENROLLED_JOURNEYS,journeyStateVariable)}
                                >
                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(journeyStateVariable, this.journeyEnrollmentType.SELF_ENROLLED_JOURNEYS)}
                            onCheckboxChange={() => {
                                this.handleSpecificJourneyEnrollments(this.journeyEnrollmentType.SELF_ENROLLED_JOURNEYS,journeyStateVariable);
                                }} 
                                checkBoxLabel = {S.getLocaleText("admin.emailCustomization.emailSettingsView.selfEnrolledJourneyLabel")}/>
                    </SkilltronUI.util.Tooltip>

                    </div>
                </div>
            </div>
        );
    },

    renderCheckboxesForJourneyTypes: function () {
        if (this.state.toIncludeJourneyTypes === false) { return (null); }

        var journeyStateVariable = 'journeysToInclude';
        return (
            <div className="settings-section checkbox-section journey-section">
                <div className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.journeyToIncludeLabel")} :<span> *</span></div>
                <div className='checkbox-container'>
                    <div className='checkbox-item module-item'>
                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(journeyStateVariable, this.journeyToInclude.ASSIGN_ALL_TOGETHER)}
                            onCheckboxChange={this.checkJourneysToInclude.bind(null, journeyStateVariable, this.journeyToInclude.ASSIGN_ALL_TOGETHER)} />
                        {S.getLocaleText("admin.emailCustomization.emailSettingsView.assignAllTogetherLabel")}
                    </div>
                    <div className='checkbox-item module-item'>
                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(journeyStateVariable, this.journeyToInclude.ASSIGN_AS_THEY_LEARN)}
                            onCheckboxChange={this.checkJourneysToInclude.bind(null, journeyStateVariable, this.journeyToInclude.ASSIGN_AS_THEY_LEARN)} />
                        {S.getLocaleText("admin.emailCustomization.emailSettingsView.assignAsTheyLearnLabel")}
                    </div>
                    <div className='checkbox-item module-item'>
                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(journeyStateVariable, this.journeyToInclude.SPECIFIC_JOURNEY)}
                            onCheckboxChange={this.checkJourneysToInclude.bind(null, journeyStateVariable, this.journeyToInclude.SPECIFIC_JOURNEY)} />
                        {S.getLocaleText("admin.emailCustomization.emailSettingsView.specificJourneyLabel")}
                    </div>
                </div>
            </div>
        );
    },

    getSpecificJourneys: function () {
        var ctrCls = "",dropDownCtrCls="";
        const isSpecificJourneyIncluded = this.state.journeysToInclude.includes(this.journeyToInclude.SPECIFIC_JOURNEY);
        const isMandatoryOrSelfEnrolled = this.state.journeyEnrollmentType.includes(this.journeyEnrollmentType.MANDATORY_JOURNEY) ||
                                          this.state.journeyEnrollmentType.includes(this.journeyEnrollmentType.SELF_ENROLLED_JOURNEYS);
        const params = {enrollmentType : this.getJourneyEnrollmentParam(this.state.journeyEnrollmentType)};
        if (this.state.toIncludeJourneyTypes === false) { return (null); }
        if (!isSpecificJourneyIncluded || (isSpecificJourneyIncluded && !isMandatoryOrSelfEnrolled)) {
            ctrCls = "hide-search";
            }
        if(this.state.toShowJourneySearch){
            dropDownCtrCls="rotate180";
        }
        else{
            dropDownCtrCls="";
        }
        const keyValue = this.state.journeyEnrollmentType?.length;
        return (
            <div className={"settings-section specific-journey journey-section {0}".format(ctrCls)} >
                <div className="journey-search">
                    <span className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.selectSpecificJourneyLabel")}</span> 
                    <span className ={`journey-search-note ${this.state.isSelectedJourneyReachedLimit ? "red-text" : ''}`}>{S.getLocaleText("admin.emailCustomization.emailSettingsView.searchJourneyLimitationLable")}</span>
                </div>
                <div className="select-journey-container">
               <div className = "select-journey" key={keyValue}>
                    <SkilltronUI.util.AutoSuggestSelector serviceUrl={"api/journey/getJourneysForAnalytics"}
                        ref="auto"
                        keyToRender={"journeyName"}
                        requestType={"POST"}
                        uniqueKeyIdentifier={"journeyId"}
                        searchPlaceHolderMsg={S.getLocaleText("admin.emailCustomization.emailSettingsView.searchJourneyLabel")}
                        onSelect={this.selectJourneyWiseData}
                        showCheckBoxToSelect={true}
                        isSearchButtonRequired={false}
                        ctrCls={ctrCls}
                        selectedOptions={this.state.selectedJourneys}
                        postParams={params}
                    />
                </div>
                <div className="selected-journey">
                    {
                        this.getSelectedJourneyItems()
                    }
                </div>
                </div>
            </div>
            );
    },

    getSelectedJourneyItems: function () {
        const {selectedJourneys} = this.state;
        if(selectedJourneys?.length == 0 )
            return "";
        return selectedJourneys.map((item)=>{
                return (
                    <div className="selected-journey-item" key={item.journeyId}>
                        <span className="selected-journey-name" title={item.journeyName.length > 15 ? item.journeyName : ""}>{item.journeyName}</span>
                        <AppButton
                            buttonCls="remove-selected-journey-close-btn"
                            buttonIconCls="icon-close-xmark"
                            isNewIcon={true}
                            clickHandler={()=>{this.removeSelectedJourneyFromList(item.journeyId)}}
                        />
                    </div>
                );
            })

    },
    
    getJourneyEnrollmentParam: function(enrollementType) {
        return enrollementType.reduce((sum, type) => sum | type, null);
    },
    

    renderSpecificJourneyToolTipContent: function (enrollmentType,journeyStateVariable) {
      return (  
        <div className="journey-tooltip-content-ctr">
            <div className="journey-tooltip-text">
                {S.getLocaleText("admin.emailCustomization.emailSettingsView.warningMessageOnEnrollment")}
            </div>
            <div className="journey-tooltip-btns">
            <AppButton 
                buttonCls="journey-cancel-btn"
                clickHandler={this.handleEnrollementTypeCancel}
                buttonLabel={S.getLocaleText("common.cancelButton")}
            />
            <AppButton 
                buttonCls="journey-proceed-btn"
                clickHandler={()=>{this.handleEnrollementTypeProceed(enrollmentType,journeyStateVariable)}}
                buttonLabel={S.getLocaleText("common.yesProceedLabel")}
            />

            </div>
        </div>
      )  
    },
    removeSelectedJourneyFromList: function (journeyId) {
        this.setState((prevState) => ({
            selectedJourneys: prevState.selectedJourneys.filter((item) => item.journeyId !== journeyId),
            isSelectedJourneyReachedLimit :!!(prevState.selectedJourneys.filter((item) => item.journeyId !== journeyId)?.length > 25)
        }));
    },
    
    removeSelectedJourneyBasedOnEnrollmentType: function (enrollmentType) {
        this.setState((prevState) => ({
            selectedJourneys: prevState.selectedJourneys.filter((item) => item.enrollmentType !== enrollmentType)
        }));
    },
    handleIsMandatoryEnrollmentSelected: function (value) {
        this.setState({isMandatoryEnrollmentSelected : value,
             isSelfEnrollmentSelected : false});
    },
    handleisSelfEnrollmentSelected: function (value) {
        this.setState({isSelfEnrollmentSelected : value,
            isMandatoryEnrollmentSelected: false
        });
    },
    handleSpecificJourneyEnrollments: function(enrollmentType,journeyStateVariable){
        if(!this.isItemChecked(journeyStateVariable,enrollmentType))
        {
            this.selectItems(journeyStateVariable, enrollmentType);
        }
        else
        {
            switch(enrollmentType)
            {
                case this.journeyEnrollmentType.MANDATORY_JOURNEY:
                    this.handleIsMandatoryEnrollmentSelected(!this.state.isMandatoryEnrollmentSelected);
                    break;
                case this.journeyEnrollmentType.SELF_ENROLLED_JOURNEYS:
                    this.handleisSelfEnrollmentSelected(!this.state.isSelfEnrollmentSelected);
                    break;
            }
        }
    },
    handleEnrollementTypeProceed: function(enrollmentType,journeyStateVariable){
        
        this.selectItems(journeyStateVariable, enrollmentType);
        this .removeSelectedJourneyBasedOnEnrollmentType(enrollmentType);
        this.handleEnrollementTypeCancel();
    },
    handleEnrollementTypeCancel: function(){
        this.setState({
            isMandatoryEnrollmentSelected : false,  
            isSelfEnrollmentSelected : false
        })
    },
    showJourneySearch:function(){
        this.setState({
           toShowJourneySearch:!this.state.toShowJourneySearch
        })
    },

    selectJourneyWiseData: function (selectedJourneys) {
        var selectedJourneyIds = selectedJourneys.map(function (journey) {
            return journey.journeyId;
        });
        var selectedJourneyName = selectedJourneys.map(function (journey) {
            return journey.journeyName;
        });
        this.setState({
            selectedJourneys: selectedJourneys,
            specificJourneyNames: selectedJourneyName,
            specificJourneyIds: selectedJourneyIds,
            isSelectedJourneyReachedLimit : selectedJourneyIds?.length > 25 ? true : false
        });
    },

    clearSelectedJourneys: function () {
        this.setState({
            specificJourneyNames:[],
            selectedJourneys:[],
            specificJourneyIds:[]
        });
    },

    renderCheckboxesForManager:function(){
        var toRender="",addMandatory=false;
        var rolesStateVariable = 'managerTypesToCc',journeyCtrCls="journey-section";
        if (this.props.emailTypeId === this.props.emailTypes.PERIODIC_JOURNEY_SUMMARY) {
            addMandatory = true;
        }
        if(this.state.managerOptions.length>0){
            var checkBoxOptions=this.state.managerOptions.map(function(option){
                return (
                    <div className='checkbox-item cc-item' key={option.managerTypeId}>
                        <SkilltronUI.util.Checkbox checked={this.isItemChecked(rolesStateVariable, option.managerTypeId)}
                            onCheckboxChange={this.selectItems.bind(null, rolesStateVariable, option.managerTypeId)} />
                        {option.managerTypeName}
                    </div>
                )
            },this);
            toRender = (
                <div className={"settings-section checkbox-section cc-section {0}".format(journeyCtrCls)} >
                    <div className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.ccOnEmailLabel")} :{addMandatory&&<span> *</span>}</div>
                    <div className="checkbox-container">
                        {checkBoxOptions}
                    </div>
                </div>
            )
        }
        return toRender;

    },

    canDisableSaveSettings: function () {
        if(this.contentRetirementEmails.includes(this.props.emailTypeId)){
            return false;
        }
        if(this.props.emailTypeId === this.props.emailTypes.MODULE_SUMMARY){
            let moduleReminderConfig = this.state.moduleReminderConfig;
            const isSelfPacedModuleSelectionInValid = ((this.state.modulesSelected?.includes(Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED)
                                                    && moduleReminderConfig.selfPacedModuleSelection === this.SELECTION_TYPES.NOTHING)
                                                ||(moduleReminderConfig.selfPacedModuleSelection === this.SELECTION_TYPES.SPECIFIC
                                                    && moduleReminderConfig.selfPacedModules?.length === 0));
            const isILTModuleSelectionInvalid = ((this.state.modulesSelected?.includes(Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM)
                                                    && moduleReminderConfig.iltModuleSelection === this.SELECTION_TYPES.NOTHING)
                                                || (moduleReminderConfig.iltModuleSelection === this.SELECTION_TYPES.SPECIFIC
                                                    && moduleReminderConfig.iltModules?.length === 0));
            const isLiveModuleSelectionInvalid = ((this.state.modulesSelected?.includes(Skilltron.model.skill.SkillModule.ModuleTypes.LIVE)
                                                    && moduleReminderConfig.liveModuleSelection === this.SELECTION_TYPES.NOTHING)
                                                || (moduleReminderConfig.liveModuleSelection === this.SELECTION_TYPES.SPECIFIC
                                                    && moduleReminderConfig.liveModules?.length === 0))
            const isEnrollmentTypeSelectionValid = ((this.state.enrollmentsSelected.includes(Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF))
                                                        || this.state.toIncludeMandatoryModules)
                                                    && (this.state.modulesSelected?.length > 0);
            return (isSelfPacedModuleSelectionInValid || isILTModuleSelectionInvalid || isLiveModuleSelectionInvalid || !isEnrollmentTypeSelectionValid);
        }
        else if(this.props.emailTypeId === this.props.emailTypes.OJT_COMPLETION){
            return !(this.state.managerTypesToCc?.length > 0)
        }
        const isValidJourneySelection = (this.state.journeysToInclude?.length > 0
                                                        && (this.state.journeysToInclude?.includes(3)
                                                            ? (this.state.specificJourneyIds?.length > 0 && !this.state.isSelectedJourneyReachedLimit ) : true)
                                                        && this.state.journeyEnrollmentType?.length > 0);
        return !(this.state.modulesSelected?.length > 0 || this.state.enrollmentsSelected?.length > 0 || isValidJourneySelection);
    },

    isFrequencyValid:function(){
        switch(this.state.frequency){
            case 'everyweek':
                return this.state.frequencyWeekValue.length > 0;
            case 'everymonth':
                return this.state.frequencyMonthValue.length > 0;
            default:
                return true;
        }
    },

    toggleMandatoryModules:function(){
        this.setState({
            toIncludeMandatoryModules:!this.state.toIncludeMandatoryModules
        });
    },

    validateAndSaveEmailSettings:function(){
        var me=this;
        if(this.isFrequencyValid()){
            this.saveEmailSettings();
        }else{
            this.setState({
                formError:true
            },function(){
                setTimeout(function(){
                    me.setState({
                        formError:false
                    });
                },5000);
            });
        }

    },
    getManagerTypeDefinitions:function(){
        var me=this;
        var getManagerTypeDefinitions=new Heuristix.AjaxCaller({
            serviceUrl:Skilltron.app.AppHelper.getServerUrl("api/admin/getManagerTypeDefinitions"),
            callType:Heuristix.AjaxCaller.MethodTypes.GET,
            callback:function(response){
                var data=JSON.parse(response);
                if(me.props.emailTypeId === me.props.emailTypes.OJT_COMPLETION){
                    data = [{
                        isFilterable:false,
                        managerTypeId:99,
                        managerTypeName:"Evaluator"
                    }, ...data]
                }
                me.setState({
                    managerOptions:data
                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        Skilltron.app.AppHelper.showLoadingMask();
        getManagerTypeDefinitions.submitRequest();
    },
    saveEmailSettings: function () {
        var me = this;
        var updatedSettings = {};
        Object.assign(updatedSettings, this.props.configData);
        updatedSettings.moduleTypes = this.state.modulesSelected;
        updatedSettings.enrollmentTypes = this.state.enrollmentsSelected;
        updatedSettings.managerTypesToCc = this.state.managerTypesToCc;
        updatedSettings.timerConfig = this.formCronExpression(this.state.frequency);
        updatedSettings.toIncludeMandatoryModules = this.state.toIncludeMandatoryModules;
        switch (this.props.emailTypeId) {
            case this.props.emailTypes.MODULE_SUMMARY:
                if(updatedSettings.toIncludeMandatoryModules){
                    if(!updatedSettings.enrollmentTypes?.includes(Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH)){
                        updatedSettings.enrollmentTypes.push(Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH);
                    }
                }else{
                    updatedSettings.enrollmentTypes = updatedSettings.enrollmentTypes?.filter(enrollmentType => enrollmentType != Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH);
                }
                updatedSettings.specificSelfpacedModules = this.state.moduleReminderConfig.selfPacedModules;
                updatedSettings.specificILTModules = this.state.moduleReminderConfig.iltModules;
                updatedSettings.specificLiveModules = this.state.moduleReminderConfig.liveModules;
                updatedSettings.isSpecificSelfpacedModule = (this.state.moduleReminderConfig.selfPacedModuleSelection === this.SELECTION_TYPES.SPECIFIC);
                updatedSettings.isSpecificILTModule = (this.state.moduleReminderConfig.iltModuleSelection === this.SELECTION_TYPES.SPECIFIC);
                updatedSettings.isSpecificLiveModule = (this.state.moduleReminderConfig.liveModuleSelection === this.SELECTION_TYPES.SPECIFIC);
                delete updatedSettings.journeysToInclude;
                delete updatedSettings.journeyEnrollmentType;
                delete updatedSettings.specificJourneys;
                delete updatedSettings.specificJourneyNames;
                delete updatedSettings.selectedJourneys;
                break;
            case this.props.emailTypes.PERIODIC_JOURNEY_SUMMARY:
                updatedSettings.journeysToInclude = this.state.journeysToInclude;
                updatedSettings.journeyEnrollmentType = this.state.journeyEnrollmentType;
                updatedSettings.specificJourneys = this.state.specificJourneyIds;
                updatedSettings.specificJourneyNames = this.state.specificJourneyNames;
                updatedSettings.selectedJourneys = this.state.selectedJourneys;
                break;
            case this.props.emailTypes.OJT_COMPLETION:
                updatedSettings = {
                    ...this.props.configData,
                    managerTypesToCc: this.state.managerTypesToCc
                };
                break;
        }
        var payload = JSON.stringify({
            emailTypeId: this.props.emailTypeId,
            configurationMetaData: JSON.stringify(updatedSettings)
        });
        if(this.props.emailTypeId === this.props.emailTypes.PERIODIC_JOURNEY_SUMMARY){
            payload = JSON.stringify({
                    emailTypeId: this.props.emailTypeId,
                    configurationMetaData: JSON.stringify({...updatedSettings,specificJourneyNames:[],selectedJourneys:[]})
                });
        }
        var saveEmailSettingsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/saveEmailSettings"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: payload,
            callback: function (response) {
                if (response === "true") {
                    me.props.onConfigChange(me.props.emailTypeId, updatedSettings);
                    me.props.onCancel();
                } else {
                    console.error("Save settings has failed");
                }
                Skilltron.app.AppHelper.hideLoadingMask();
            }

        });
        Skilltron.app.AppHelper.showLoadingMask();
        saveEmailSettingsOperation.submitRequest();

    },

    // setEmailSettingsForDueEmail:function(emailSettings){
    //     //To be done
    // },

    setEmailSettingsForSetFrequency: function (emailSettings) {
        var configuration = this.parseCronExpression(emailSettings.timerConfig);
        this.setState({
            modulesSelected: emailSettings.moduleTypes || [],
            enrollmentsSelected: emailSettings.enrollmentTypes || [],
            managerTypesToCc: emailSettings.managerTypesToCc || [],
            toIncludeMandatoryModules:  typeof emailSettings.toIncludeMandatoryModules === "string"
                                            ? (emailSettings.toIncludeMandatoryModules === "true")
                                            : (emailSettings.toIncludeMandatoryModules || false),
            toIncludeModuleTypes: typeof emailSettings.toIncludeModuleTypes === "undefined" || emailSettings.toIncludeModuleTypes,
            toIncludeEnrollmentTypes: typeof emailSettings.toIncludeEnrollmentTypes === "undefined" || emailSettings.toIncludeEnrollmentTypes,
            journeysToInclude: emailSettings.journeysToInclude || [],
            journeyEnrollmentType: emailSettings.journeyEnrollmentType || [],
            specificJourneyIds: emailSettings.specificJourneys || [],
            specificJourneyNames: emailSettings.specificJourneyNames || [],
            selectedJourneys: emailSettings.selectedJourneys || []
        });
        this.setFrequencyAndValue(configuration);
    },

    setFrequencyAndValue: function (config) {
        var frequencyStateVariable = 'frequency';
        switch (config.type) {
            case 'everyday':
                this.setOnState(frequencyStateVariable, 'everyday');
                break;
            case 'everyweekday':
                this.setOnState(frequencyStateVariable, 'everyweekday');
                break;
            case 'everyweek':
                this.setState({
                    frequency: 'everyweek',
                    frequencyWeekValue: config.value
                });
                break;

            case 'everymonth':
                this.setState({
                    frequency: 'everymonth',
                    frequencyMonthValue: config.value
                });
                break;

        }

    },
 
    getValuesFromOptions: function (options) {
        var values = options.map(function (option) {
            if(option.value===0){
                return 0;
            }
            return option.value || option
        });
        return values;
    },

    formCronExpression: function (type) {
        var baseExpression = ["*", "*", "*", "*", "*"];
        var formedExpression;
        var getFormattedValues = function (values) {
            var executingDays;
            if (values.length > 1) {
                executingDays = values.join(',');
            } else {
                executingDays = values[0];
            }
            return executingDays;
        };
        if (type === 'everyweekday') {
            baseExpression[4] = "1-5";
        } else if (type === 'everyweek') {
            baseExpression[4] = getFormattedValues(this.getValuesFromOptions(this.state.frequencyWeekValue));
        } else if (type === 'everymonth') {
            baseExpression[2] = getFormattedValues(this.getValuesFromOptions(this.state.frequencyMonthValue));
        }
        formedExpression = baseExpression;
        return formedExpression.join(" ");
    },

    parseCronExpression: function (expression) {
        var arrayExpr = expression ? expression.split(' ') : [];
        var isEveryDay = arrayExpr.every(function (expr) { return expr === "*" });
        if (isEveryDay) {
            return {
                type: 'everyday'
            }
        } else if (arrayExpr[4] === "1-5") {
            return {
                type: "everyweekday"
            }
        } else if (arrayExpr[4] !== "1-5" && arrayExpr[4]!=="*") {
            return {
                type: "everyweek",
                value: arrayExpr[4].split(',')
            }
        } else {
            return {
                type: "everymonth",
                value: arrayExpr[2].split(',')
            }
        }
    },

    setOnState: function (stateVariable, value) {
        let newState = {};
        newState[stateVariable] = value;
        this.setState(newState);
    },

    getFormTitle: function () {
        if (this.props.emailTypeId === this.props.emailTypes.CLASSROOM_MODULE_PUBLISH_NOTIFICATION) {
            return S.getLocaleText("admin.emailCustomization.emailSettingsView.sentEmailWhenDueDateCloseMsg");
        } else if (this.props.emailTypeId === this.props.emailTypes.OJT_COMPLETION) {
            return S.getLocaleText("admin.emailCustomization.emailSettingsView.sentEmailWhenskydiveCompleted");
        } else {
            return S.getLocaleText("admin.emailCustomization.emailSettingsView.sentEmailForSetFrequencyMsg");
        }
    },


    selectItems: function (stateItem, updatedValue) {
        var currentValues = [];
        Object.assign(currentValues, this.state[stateItem]);
        if (!currentValues.includes(updatedValue)) {
            currentValues.push(updatedValue);
            this.setOnState(stateItem, currentValues);
        } else {
            var itemToRemove = currentValues.indexOf(updatedValue);
            currentValues.splice(itemToRemove, 1);
            this.setOnState(stateItem, currentValues);
        }

    },

    isItemChecked: function (stateItem, currentItem) {
        return this.state[stateItem].includes(currentItem);
    },

    checkJourneysToInclude: function (stateItem,updatedValue) {
        var currentValues = [];
        Object.assign(currentValues, this.state[stateItem]);
        if (currentValues.includes(this.journeyToInclude.SPECIFIC_JOURNEY)||updatedValue===this.journeyToInclude.SPECIFIC_JOURNEY) {
            this.setState({
                specificJourneyNames: [],
                selectedJourneys:[],
                specificJourneyIds:[]
            });
        }
        if (!currentValues.includes(updatedValue)) {
            if (updatedValue === this.journeyToInclude.SPECIFIC_JOURNEY) {
                this.setState({
                    journeysToInclude: [3]
                });
            }
            else {
                currentValues.push(updatedValue);
                if (currentValues.includes(this.journeyToInclude.SPECIFIC_JOURNEY)) {
                    var itemToRemove = currentValues.indexOf(this.journeyToInclude.SPECIFIC_JOURNEY);
                    currentValues.splice(itemToRemove, 1);
                }
                this.setOnState(stateItem, currentValues);
            }
        } else {
            var itemToRemove = currentValues.indexOf(updatedValue);
            currentValues.splice(itemToRemove, 1);
            this.setOnState(stateItem, currentValues);
        }
        this.setState({
            toShowJourneySearch:false
        });
    },

    selectFrequencies: function (frequency) {
        var frequenciesSelected = [];
        Object.assign(frequenciesSelected, this.state.frequenciesSelected);
        if (!frequenciesSelected.includes(frequency)) {
            frequenciesSelected.push(frequency);
            this.setOnState('frequenciesSelected', frequenciesSelected);

        } else {
            var frequencyToRemove = frequenciesSelected.indexOf(frequency);
            frequenciesSelected.splice(frequencyToRemove, 1);
            this.setOnState('frequenciesSelected', frequenciesSelected);
        }
    },

    renderFrequencySettingsBasedOnEmailType: function () {
        if(this.props.emailTypeId === this.props.emailTypes.OJT_COMPLETION) return;
        var frequencyStateVariable = 'frequency';
        var journeyCtrCls = "", addMandatory = false;
        if (this.props.emailTypeId === this.props.emailTypes.PERIODIC_JOURNEY_SUMMARY) {
            journeyCtrCls = "journey-section";
            addMandatory = true;
        }
        //This portion includes the frequency options for emailTypeId 31 which is commented.
        // var dueTypes=[
        //     {
        //         value:1,
        //         label:"Weeks"
        //     },
        //     {
        //         value:2,
        //         label:"Months"
        //     }
        // ];
        // if(this.props.emailTypeId===this.props.emailTypes.CLASSROOM_MODULE_PUBLISH_NOTIFICATION){
        //     return (
        //         <div className="reminder-frequency-section">
        //             <div className="settings-section input-section">
        //                     <SkilltronUI.util.Checkbox cls='freq-check' checked={this.isItemChecked(frequencyStateVariable,'freq1')} onCheckboxChange={this.selectItems.bind(null,frequencyStateVariable,'freq1')} />
        //                     <div className="title">Emails to be sent out</div>
        //                     <input className="due-period" type="number" name="duePeriod" value={this.state.duePeriod} onChange={this.handleChange.bind(this,'duePeriod')} min={1}/>
        //                     <SelectControl className="duetype-dropdown"
        //                     value={this.state.dueType}
        //                     options={dueTypes}
        //                     onChange={this.handleDropdownChange.bind(this,'dueType')}
        //                     placeholder="Select Due Period Type"
        //                    clearable={false} />
        //                    <div className="title">before due date</div>
        //                 </div>
        //                 <div className="settings-section input-section">
        //                     <SkilltronUI.util.Checkbox cls='freq-check' checked={this.isItemChecked(frequencyStateVariable,'freq2')} onCheckboxChange={this.selectItems.bind(null,frequencyStateVariable,'freq2')}  />
        //                     <div className="title">Emails to be sent out everyday</div>
        //                     <input className="due-period2" type="number" name="duePeriod2" value={this.state.duePeriod2} onChange={this.handleChange.bind(this,'duePeriod2')} min={1}/>
        //                     <SelectControl className="duetype-dropdown"
        //                     value={this.state.dueType2}
        //                     options={dueTypes}
        //                     onChange={this.handleDropdownChange.bind(this,'dueType2')}
        //                     placeholder="Select Due Period Type"
        //                    clearable={false} />
        //                    <div className="title">before due date</div>
        //                 </div>
        //         </div>
        //     )
        // }else if(this.props.emailTypeId===this.props.emailTypes.MODULE_DUE_REMINDER_NOTIFICATION){
        return (
            <div className={"settings-section radio-section reminder-frequency-radio {0}".format(journeyCtrCls)} >
                <div className="title">{S.getLocaleText("admin.emailCustomization.emailSettingsView.reminderFrequencyLabel")} :{addMandatory&&<span> *</span>}</div>
                <div className="checkbox-container">
                    <SkilltronUI.util.RadioGroup className="frequency-radio-group" onChange={this.handleFrequencyChange} value={this.state[frequencyStateVariable]} options={this.getOptionsForFrequency()} />
                </div>
                {this.state.formError ? this.displayErrorMessage() : ""}
            </div>
        );
        // }
    },

    displayErrorMessage:function(){
        return (
            <div className="error-message text-danger">
                {S.getLocaleText("admin.emailCustomization.emailSettingsView.daysCanNotEmptyMsg")}
            </div>
        )
    },

    getOptionsForFrequency: function () {
        return [
            {
                value: 'everyday',
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.everyDayLabel")
            },
            {
                value: 'everyweekday',
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.everyWeekDayLabel")
            },
            {
                value: 'everyweek',
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.everyWeekLabel"),
                content: (
                    <SelectControl className="duetype-dropdown week-dropdown"
                        value={this.state.frequencyWeekValue}
                        options={this.getDays()}
                        onChange={this.handleDropdownChange.bind(this, 'frequencyWeekValue')}
                        placeholder={S.getLocaleText("admin.emailCustomization.emailSettingsView.selectDaysPlaceHolder")}
                        clearable={false}
                        disabled={this.state.frequency !== 'everyweek'}
                        multi={true}
                    />
                )
            },
            {
                value: 'everymonth',
                label: S.getLocaleText("admin.emailCustomization.emailSettingsView.everyMonthLabel"),
                content: (
                    <SelectControl className="duetype-dropdown week-dropdown"
                        value={this.state.frequencyMonthValue}
                        options={this.getDayNumbers()}
                        onChange={this.handleDropdownChange.bind(this, 'frequencyMonthValue')}
                        placeholder={S.getLocaleText("admin.emailCustomization.emailSettingsView.selectDatesPlaceHolder")}
                        clearable={false}
                        disabled={this.state.frequency !== 'everymonth'}
                        multi={true}
                    />
                )
            }
        ];
    },


    getDayNumbers: function () {
        var dayNumbers = [];
        for (var i = 1; i < 29; i++) {
            var dateString="2012-10-{0}".format(i); //Considering October month which has 31 days to show all days from 1 to 31.
            var label= i===1 ? S.getLocaleText("admin.emailCustomization.emailSettingsView.firstDayLabel") : moment(dateString).format('Do')
            dayNumbers.push(
                {
                    value: i,
                    label: label
                }
            )
        }
        var lastDayOption={
            value:"L",
            label:S.getLocaleText("admin.emailCustomization.emailSettingsView.lastDayLabel")
        };

        dayNumbers.push(lastDayOption);

        return dayNumbers;
    },

    getDays: function () {
        var days = moment.weekdays();
        var daysOptions = [];
        for (var i = 0; i < 7; i++) {
            daysOptions.push(
                {
                    value: i,
                    label: days[i]
                }
            )
        }
        return daysOptions;
    },

    handleChange: function (name, e) {
        var change = {};
        change[name] = e.target.value;
        this.setState(change);
    },

    handleFrequencyChange: function (option) {
        this.setState({
            frequencyMonthValue: [],
            frequencyWeekValue: [],
            frequency: option.value
        });
    },

    handleDropdownChange: function (name, value) {
        this.setOnState(name, value);
    },

    toggleModuleSelector(moduleType = 0, isConfirm = false){
        if(this.isUserOnNewSearch()){
            this.setState({inputSearchtext: ''});
        }
        const me=this;
        let callback = Utils.emptyFn;
        let newState = {
            viewSelectedModule: false,
            showModuleSelector: !this.state.showModuleSelector
        };
        if(moduleType){
            newState.selectedModuleType = moduleType;
        }
        if(isConfirm || this.state.moduleReminderConfigMirror === null || !this.state.showModuleSelector){
            newState.moduleReminderConfigMirror= this.getModuleReminderConfig(this.state.moduleReminderConfig);
            if(isConfirm){
                callback = me.toggleViewSelectedModules(me.state.selectedModuleType);
            }
        }
        else{
            newState.moduleReminderConfig= this.getModuleReminderConfig(this.state.moduleReminderConfigMirror);
        }
        const oldModuleCount = this.getModuleListForSpecificModuleType(this.state.selectedModuleType,this.state.moduleReminderConfigMirror).length;
        if(oldModuleCount === 0 && newState.moduleReminderConfigMirror){
            newState.moduleReminderConfigMirror= this.state.moduleReminderConfigMirror;
            newState.moduleReminderConfigMirror.isNew = true;
        }
        this.setState(newState,callback);
    },

    onModuleSelection(selectedModule){
        const newModuleReminderConfig = this.state.moduleReminderConfig;
        const updateModulesList=(list,value)=>{
            let index = list.indexOf(value);
            if(index === -1)
                list.push(value)
            else
                list.splice(index,1)
            return list;
        }
        switch (this.state.selectedModuleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                newModuleReminderConfig.selfPacedModules= updateModulesList(newModuleReminderConfig.selfPacedModules,selectedModule.moduleId);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                newModuleReminderConfig.liveModules= updateModulesList(newModuleReminderConfig.liveModules,selectedModule.moduleId);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                newModuleReminderConfig.iltModules= updateModulesList(newModuleReminderConfig.iltModules,selectedModule.moduleId);
                break;
        }
        this.setState({
            moduleReminderConfig: {...newModuleReminderConfig}
        })
    },

    onSelectionTypeChange(option, moduleType){
        let newModuleReminderConfig = this.state.moduleReminderConfig;
        switch (moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                newModuleReminderConfig.selfPacedModuleSelection= option.value;
                if(option.value === this.SELECTION_TYPES.ALL){
                    newModuleReminderConfig.selfPacedModules = [];
                }else if(option.value === this.SELECTION_TYPES.SPECIFIC){
                    newModuleReminderConfig.selfPacedModules = [...this.state.moduleReminderConfigMirror.selfPacedModules];
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                newModuleReminderConfig.liveModuleSelection= option.value;
                if(option.value === this.SELECTION_TYPES.ALL){
                    newModuleReminderConfig.liveModules = [];
                }else if(option.value === this.SELECTION_TYPES.SPECIFIC){
                    newModuleReminderConfig.liveModules = [...this.state.moduleReminderConfigMirror.liveModules];
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                newModuleReminderConfig.iltModuleSelection= option.value;
                if(option.value === this.SELECTION_TYPES.ALL){
                    newModuleReminderConfig.iltModules = [];
                }else if(option.value === this.SELECTION_TYPES.SPECIFIC){
                    newModuleReminderConfig.iltModules = [...this.state.moduleReminderConfigMirror.iltModules];
                }
                break;
        }
        this.setState({
            moduleReminderConfig: newModuleReminderConfig
        })
    },

    renderModuleSelector(){
        const me=this;
        let moduleReminderConfig;
        let moduleTypeText, currentModuleCount;
        switch (this.state.selectedModuleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                moduleReminderConfig = this.state.moduleReminderConfig.selfPacedModules;
                moduleTypeText = "self-paced";
                currentModuleCount = this.state.moduleReminderConfig.selfPacedModules.length;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                moduleReminderConfig = this.state.moduleReminderConfig.iltModules;
                moduleTypeText = "classroom";
                currentModuleCount = this.state.moduleReminderConfig.iltModules.length;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                moduleReminderConfig = this.state.moduleReminderConfig.liveModules;
                moduleTypeText = "live";
                currentModuleCount = this.state.moduleReminderConfig.liveModules.length;
                break;
        }
        const defaultFilters = [{
            fieldName:"MODULE_TYPE",
            options: [
                {
                    value: moduleTypeText
                }
            ]
        }];
        const oldModules = this.getModuleListForSpecificModuleType(this.state.selectedModuleType,this.state.moduleReminderConfigMirror);
        const newlySelectedModuleCount = currentModuleCount - oldModules.length;
        return(
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <div className={"import-activities-container module-search-results-view"}>
                        <AppButton buttonIconCls="corp-cross-icon-36"
                                   buttonCls="close-btn"
                                   buttonIconCtrCls="close-icon"
                                   isNewIcon={true}
                                   clickHandler={()=>this.toggleModuleSelector()}/>
                        <div className={`explore-preview-container below-search-header ${this.isUserOnNewSearch() && "new-search-widget-wrapper"}`}>
                            {
                                this.isUserOnNewSearch() ?
                                    <div className="email-type-new-search-view">
                                        <SkilltronUI.view.searchV2.SearchBarV2
                                            inputSearchtext={this.state.inputSearchtext}
                                            userContext={this.props.userContext}
                                            placeholder={S.getLocaleText("exploreView.searchInputPlaceHolder")}
                                            isArtifactSearchEnabled={false}
                                            excludeContentSuggestions={true}
                                        />
                                        <SkilltronUI.view.searchV2.TrainerSearchWidgetV2
                                            moduleSearchText={this.state.inputSearchtext}
                                            user={this.props.user}
                                            showFilter={true}
                                            hideTabs={true}
                                            isJourneyPage={true}
                                            selectModulesForStandardJourney={true}
                                            currentTabId={1}
                                            showFirst={['module']}
                                            allowedLearningTypes={['module']}
                                            selectedFilters={[
                                                {
                                                    fieldName: 'content_type.keyword',
                                                    options: [
                                                        {
                                                            type: 'normal',
                                                            label: moduleTypeText,
                                                            value: moduleTypeText,
                                                        }
                                                    ],
                                                    searchTerm: '',
                                                    isTruncated: false,
                                                },
                                            ]}
                                            filterOptionsToBeDisabled={["Content Type"]}
                                            moduleIdsToExclude={oldModules}
                                            selectedLearningItems={(moduleReminderConfig || []).map(item => ({
                                                id: item
                                            }))}
                                        />
                                    </div>
                                : 
                                    <SkilltronUI.view.JourneyModuleListingView
                                        user={this.props.user}
                                        ctrCls="col-md-12 col-lg-12"
                                        userContext={this.props.userContext}
                                        toAllowModuleSelection={true}
                                        addedModuleIdCollection={moduleReminderConfig}
                                        onModuleSelection={this.onModuleSelection}
                                        defaultFilters={defaultFilters}
                                        onSelectAllCurrentPageModules={this.onSelectAllCurrentPageModules}
                                        moduleIdsToExclude={oldModules}
                                    />
                            }
                        </div>
                        <div className={"button-container"}>
                            <AppButton buttonCls={"close-icon secondary-button"}
                                        buttonLabel={"admin.emailCustomization.emailSettingsView.selectAllLabel"}
                                       clickHandler={()=>this.onSelectAllClick()}/>
                            <AppButton buttonLabel={S.getLocaleText("admin.emailCustomization.emailSettingsView.addSelectedModules").format(newlySelectedModuleCount)}
                                       disabled={newlySelectedModuleCount === 0}
                                       buttonCls="add-activity-btn"
                                       clickHandler={()=>this.toggleModuleSelector(_, true)}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
                );
    },

    getModuleListForSpecificModuleType(moduleType,moduleReminderConfig = null){
        moduleReminderConfig = (moduleReminderConfig || this.state.moduleReminderConfig);
        switch (moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                return [...moduleReminderConfig.selfPacedModules];
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                return [...moduleReminderConfig.iltModules];
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                return [...moduleReminderConfig.liveModules];
            default:
                return [];
        }
    },

    toggleViewSelectedModules(moduleType = 0){
        if(moduleType){
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.emailCustomization.emailSettingsView.loadingModules")});
            let modules = this.getModuleListForSpecificModuleType(moduleType);
            const setOfModules = modules.slice(0,this.noOfModulesPerSet);
            let promiseList = [];
            promiseList.push(new Promise(resolve => this.getModuleDetails(setOfModules, resolve)));
            promiseList.push(new Promise(resolve => this.getModuleDescription(setOfModules, resolve)));
            Promise.all(promiseList).then(data => {
                const moduleDetails = JSON.parse(data[0]).map(module => {
                    module.description = JSON.parse(data[1]).find(m => m.moduleId == module.moduleId).description;
                    return module;
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                const moduleReminderConfigMirror= this.getModuleReminderConfig(this.state.moduleReminderConfig);
                if(this.state.moduleReminderConfigMirror.isNew){
                    moduleReminderConfigMirror.isNew= true;
                }
                this.setState({
                    selectedModuleType: moduleType,
                    viewSelectedModule: true,
                    selectedModulesDetail: moduleDetails,
                    moduleReminderConfigMirror: moduleReminderConfigMirror,
                })
            })
        }
        else{
            this.setState({
                viewSelectedModule: false,
                moduleReminderConfig: this.getModuleReminderConfig(this.state.moduleReminderConfigMirror),
            })
        }
    },

    getModuleDetails(moduleIds,resolve){
        const moduleIdParam = moduleIds.reduce((pre,cur)=>pre+"&moduleIds="+cur,"");
        const getModuleDetail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module?isForLearner=false&learnerId=null{0}".format(moduleIdParam)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: resolve
        });
        getModuleDetail.submitRequest();
    },

    getModuleDescription(moduleIds,resolve){
        const getModuleDetail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesDescription"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleIds),
            callback: resolve
        });
        getModuleDetail.submitRequest();
    },

    onModuleRemove(moduleId){
        let selectedModulesDetail = this.state.selectedModulesDetail.filter(m=>m.moduleId !== moduleId);
        let moduleReminderConfig= { ...this.state.moduleReminderConfig};
        let callBack = selectedModulesDetail.length === 0 ?
                                (this.state.moduleReminderConfigMirror?.isNew
                                    ? () => this.toggleModuleSelector(this.state.selectedModuleType)
                                    : this.onConfirmModuleSelection)
                                    : Utils.emptyFn;
        switch (this.state.selectedModuleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                moduleReminderConfig.selfPacedModules = moduleReminderConfig.selfPacedModules.filter(m=> m !== moduleId);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                moduleReminderConfig.iltModules = moduleReminderConfig.iltModules.filter(m=> m !== moduleId);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                moduleReminderConfig.liveModules = moduleReminderConfig.liveModules.filter(m=> m !== moduleId);
                break;
        }
        this.setState({
            moduleReminderConfig: moduleReminderConfig,
            selectedModulesDetail: selectedModulesDetail
        },callBack)
    },

    onConfirmModuleSelection(){
        let newState = {
            viewSelectedModule: false,
        }
        if(this.state.moduleReminderConfigMirror?.isNew){
            newState.moduleReminderConfigMirror = this.getModuleReminderConfig(this.state.moduleReminderConfigMirror);
        }
        this.setState(newState);
    },

    renderModuleCard(module){
        let typeText;
        switch (module.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                typeText=S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                typeText=S.getLocaleText("skillDetailedView.moduletypes.classroom");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                typeText=S.getLocaleText("skillDetailedView.moduletypes.live");
                break;
        }
        return(<div className="module-card" key={module.moduleId}>
            <div className="card-img">
                <img alt={module.name} src={module.moduleImageUrl}/>
            </div>
            <AppButton buttonLabel={"common.remove"}
                        buttonCls="module-remove-btn"
                        clickHandler={()=>this.onModuleRemove(module.moduleId)} />
            <div className="card-desc">
                <div className="module-name" title={module.name}>{module.name}</div>
                <div className="module-skill" title={module.skillName}>{module.skillName}</div>
                <div className="module-desc" title={module.description}>{module.description}</div>
                <div className="module-type">{typeText}</div>
            </div>
        </div>)
    },

    onModalBodyScroll(event) {
        const wrapperEl = event.target;
        const me = this;
        const moduleList = this.getModuleListForSpecificModuleType(this.state.selectedModuleType);
        const currentModuleCount = this.state.selectedModulesDetail.length;
        const allItemsShown = this.state.selectedModulesDetail.length >= moduleList.length;
        if ((wrapperEl.scrollTop + wrapperEl.offsetHeight + 50) >= wrapperEl.scrollHeight && !allItemsShown && !this.state.isLoadingMoreModule) {
            me.setState({
                isLoadingMoreModule: true
            },()=>{
                let newModuleList = moduleList.slice(currentModuleCount, currentModuleCount + me.noOfModulesPerSet);
                let promiseList = [];
                promiseList.push(new Promise(resolve => this.getModuleDetails(newModuleList, resolve)));
                promiseList.push(new Promise(resolve => this.getModuleDescription(newModuleList, resolve)));
                Promise.all(promiseList).then(data=>{
                    const moduleDetails = JSON.parse(data[0]).map(module => {
                        module.description = JSON.parse(data[1]).find(m => m.moduleId == module.moduleId).description;
                        return module;
                     });
                    me.setState({
                        isLoadingMoreModule: false,
                        selectedModulesDetail: me.state.selectedModulesDetail.concat(moduleDetails)
                    })
                })
            })
        }
    },

    isUserOnNewSearch(){
        return !!this.props.user.isCerebroSearchEnabled();
    },

    viewSelectedModules(){
        let modules = this.state.selectedModulesDetail;
        const LoadingMore = this.state.isLoadingMoreModule ?
                                (<div className="load-more-container">
                                    <SkilltronUI.util.LoadingMore/>
                                </div>)
                                : null;
        const isNew = this.state.moduleReminderConfigMirror?.isNew || false;
        return (<SkilltronUI.util.LocalizedOverlay ctrCls={"module-view-overlay"}>
                    <div className={`module-view-modal ${this.isUserOnNewSearch() && 'new-search-module-view-modal'}`}>
                        <div className="close-icon-ctr">
                            <AppButton buttonIconCls="icon-close-delete"
                                        buttonCls="close-icon"
                                        clickHandler={() => isNew ? this.toggleViewSelectedModules() : this.onConfirmModuleSelection()}/>
                        </div>
                        <div className="module-view-heading">
                            <div className={"module-view-title"+(isNew ? "" : " clickable")} onClick={(!isNew) ? this.onConfirmModuleSelection : Utils.emptyFn}>
                                {(!isNew) && <AppIcon iconCls="icon-next-resp" isNewIcon={true} />}
                                {S.getLocaleText("admin.emailCustomization.emailSettingsView.listOfSelectedModules")}
                            </div>
                            {!isNew && (<div className="add-container" onClick={()=>this.toggleModuleSelector(this.state.selectedModuleType)}>
                                <AppIcon iconCls="corp-plus-icon" isNewIcon={true} />
                                <span>{S.getLocaleText("admin.emailCustomization.emailSettingsView.addModules")}</span>
                            </div>)}
                        </div>
                        <div className="module-view-body-container">
                            <Scrollbars onScroll={this.onModalBodyScroll}>
                                <div>
                                    <div className={`module-view-body ${this.isUserOnNewSearch() && 'new-search-content-card'}`}>
                                        {this.isUserOnNewSearch() 
                                            ? modules.map(module => (
                                                <div key={module.moduleId}>
                                                    <SkilltronUI.view.searchV2.LearningContentCardV2
                                                        module={module}
                                                        removeModule={true}
                                                    />
                                                </div>))
                                            : modules.map(module=>this.renderModuleCard(module))
                                        }
                                    </div>
                                    {LoadingMore}
                                </div>
                            </Scrollbars>
                        </div>
                        <div className="module-view-footer">
                                <AppButton buttonLabel={"common.confirmButton"}
                                    clickHandler={this.onConfirmModuleSelection} />
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>)
    },

    setSelectedModules(moduleType){
        let modulesSelected = [...this.state.modulesSelected];
        let moduleReminderConfig = this.getModuleReminderConfig(this.state.moduleReminderConfig);
        if(this.state.modulesSelected.includes(moduleType)){
            modulesSelected = modulesSelected.filter(type => type !== moduleType);
            switch (moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    moduleReminderConfig.selfPacedModuleSelection= this.SELECTION_TYPES.NOTHING;
                    moduleReminderConfig.selfPacedModules= [];
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    moduleReminderConfig.iltModuleSelection= this.SELECTION_TYPES.NOTHING;
                    moduleReminderConfig.iltModules= [];
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    moduleReminderConfig.liveModuleSelection= this.SELECTION_TYPES.NOTHING;
                    moduleReminderConfig.liveModules= [];
                    break;
            }
        }
        else{
            modulesSelected.push(moduleType);
            switch (moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    moduleReminderConfig.selfPacedModuleSelection= this.SELECTION_TYPES.ALL;
                    moduleReminderConfig.selfPacedModules= [];
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    moduleReminderConfig.iltModuleSelection= this.SELECTION_TYPES.ALL;
                    moduleReminderConfig.iltModules= [];
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    moduleReminderConfig.liveModuleSelection= this.SELECTION_TYPES.ALL;
                    moduleReminderConfig.liveModules= [];
                    break;
            }
        }
        this.setState({
            moduleReminderConfig,
            modulesSelected
        })
    },

    onSelectAllCurrentPageModules(allModules){
        let moduleReminderConfig = this.getModuleReminderConfig(this.state.moduleReminderConfig);
        const selectAllModules =(listOfModules)=>{
            let newModuleList=[...listOfModules];
            allModules.forEach(module=>{
                if(!listOfModules.includes(module.moduleId)){
                    newModuleList.push(module.moduleId);
                }
            })
            return newModuleList;
        }
        switch (this.state.selectedModuleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                moduleReminderConfig.selfPacedModules= selectAllModules(moduleReminderConfig.selfPacedModules);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                moduleReminderConfig.iltModules= selectAllModules(moduleReminderConfig.iltModules);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                moduleReminderConfig.liveModules= selectAllModules(moduleReminderConfig.liveModules);
                break;
        }
        this.setState({
            moduleReminderConfig
        })
    },

    onSelectAllClick(){
        this.isUserOnNewSearch() 
            ? this.onSelectAllCurrentPageModules(this.state.modulesList) 
            : Skilltron.app.AppHelper.fire("corporateflow:onSelectAllCurrentPageModules",this);
    },

    journeyToInclude: {
        ASSIGN_ALL_TOGETHER: 1,
        ASSIGN_AS_THEY_LEARN: 2,
        SPECIFIC_JOURNEY:3
    },

    journeyEnrollmentType: {
        MANDATORY_JOURNEY: 1,
        SELF_ENROLLED_JOURNEYS:2
    },

    emailsNeedOnlySchedular: [
        Skilltron.model.EmailTypes.LEARNER_RECOMMENDATION_EMAIL,
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_TRAINER,
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_ADMIN
    ],

    contentRetirementEmails: [
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_TRAINER,
        Skilltron.model.EmailTypes.CONTENT_RETIREMENT_ADMIN
    ],

});
