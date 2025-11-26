/**
 * Created by ragu on 30-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzSharePreferences = React.createClass({

    mixins: [SkilltronUI.mixin.LXPTrainerViewNavigationMixin],

    propTypes: {
        shareType: React.PropTypes.number.isRequired,
        onSharePreferenceChange: React.PropTypes.func,
        allowedSkills: React.PropTypes.array,
        availableTeams: React.PropTypes.array,
        allowedPrograms: React.PropTypes.array,
        selectedSkillId: React.PropTypes.number,
        selectedTeamId: React.PropTypes.number,
        onSkillSelection: React.PropTypes.func,
        onProgramSelection: React.PropTypes.func,
        onColleagueSelection: React.PropTypes.func,
        selectedColleaguesCount: React.PropTypes.number,
        mobileCls: React.PropTypes.bool,
        user: React.PropTypes.object,
        allowedBatches: React.PropTypes.array,
        selectedBatchId: React.PropTypes.number,
        selectedProgramId: React.PropTypes.number,
        selectedContextId: React.PropTypes.number,
        onBatchSelection: React.PropTypes.func,
        onSpecificUserContextChange: React.PropTypes.func,
        disableProgramSelect: React.PropTypes.bool,
        allowedShareTypes: React.PropTypes.array,
        buzzType: React.PropTypes.number,
        isTeamSpecific: React.PropTypes.bool,
        toShowOnlyContentFolders: React.PropTypes.bool,
        isSpecificUser: React.PropTypes.bool,
        programData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onSharePreferenceChange: Utils.emptyFn,
            onSkillSelection: Utils.emptyFn,
            allowedBatches: [],
            selectedBatchId: 0,
            selectedProgramId: 0,
            selectedContextId: 0,
            selectedTeamId: 0,
            onColleagueSelection: Utils.emptyFn,
            onBatchSelection: Utils.emptyFn,
            onProgramSelection: Utils.emptyFn,
            onSpecificUserContextChange: Utils.emptyFn,
            disableProgramSelect: true,
            allowedShareTypes: [],
            isTeamSpecific: false,
            toShowOnlyContentFolders: false,
            isSpecificUser: false,
            programData: {}
        };
    },

    getInitialState: function () {
        return {
            currentCourseBatches: []
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.shareType !== nextProps.shareType)
        {
            this.forceUpdate();
        }
    },

    selectSharePreference: function (event) {
        var sharePref = parseInt(event.currentTarget.getAttribute('data-shareType'));
        this.props.onSharePreferenceChange(sharePref);
    },

    checkAndDisplayBatchesDropdown: function () {
        var batchData = [], indexOfBatchItemToSelect = 0, batchDropDown = "";
        if (this.props.user.isK12Segment()) {
            this.props.allowedBatches.forEach(function (batch) {
                batchData.push({
                    batchId: batch.batchId,
                    display: batch.batchName,
                    label: batch.batchName
                });
            });

            if (batchData.length > 0) {
                indexOfBatchItemToSelect = batchData.findIndex(function (batch) {
                    return (batch.batchId === this.props.selectedBatchId);
                }, this);
                indexOfBatchItemToSelect = (indexOfBatchItemToSelect > 0) ? indexOfBatchItemToSelect : 0;
                batchDropDown = <SkilltronUI.util.Dropdown key={"batch-" + indexOfBatchItemToSelect}
                                                           ctrCls="buzz-context-dropdown batch-dropdown"
                                                           defaultItemIndex={indexOfBatchItemToSelect}
                                                           items={batchData} onSelect={this.updateBatchContext}/>;
            }
        }
        return batchDropDown;
    },

    renderProgramsDropDown: function () {
        var programData = [], selectedProgramIndex = 0;
        this.props.allowedPrograms.forEach(function (program) {
            programData.push({
                programId: program.programId,
                display: program.programName,
                label: program.programName
            });
        });

        if (programData.length > 0) {
            selectedProgramIndex = programData.findIndex(function (program) {
                return program.programId === this.props.selectedProgramId
            }, this);
            selectedProgramIndex = (selectedProgramIndex === -1) ? 0 : selectedProgramIndex;
        }

        return <div className="program-preference" key={"program-" + selectedProgramIndex}>
            <div className="share-preference-description text-capitalize">
                {S.getLocaleText("buzzView.sharePreferences.shareWithEveryone").format("")}
            </div>
            <SkilltronUI.util.Dropdown ctrCls="buzz-context-dropdown"
                                       defaultItemIndex={selectedProgramIndex}
                                       items={programData} onSelect={this.updateProgramContext}/>
        </div>;
    },

    renderSpecificContextDropDown: function () {
        if (this.props.buzzType !== 1) {
            return <div className="program-preference" key={"context-"}>
                <div className="share-preference-description text-capitalize">
                    {S.getLocaleText("buzzView.sharePreferences.SelectedAudienceWithoutContext")}
                </div>
            </div>
        }
        var programData = [], selectedContextIndex = 0;
        this.props.allowedPrograms.forEach(function (program) {
            programData.push({
                programId: program.programId,
                value: program.programId,
                display: program.programName,
                label: program.programName
            });
        });

        if (programData.length > 0) {
            selectedContextIndex = programData.findIndex(function (program) {
                return program.programId === this.props.selectedContextId;
            }, this);
            selectedContextIndex = (selectedContextIndex === -1) ? 0 : selectedContextIndex;
        }

        return <div className="program-preference" key={"context-" + selectedContextIndex}>
            <div className="share-preference-description text-capitalize">
                {this.props.toShowOnlyContentFolders ? S.getLocaleText("buzzView.sharePreferences.selectAudienceLabelForLearner").format("") : S.getLocaleText("buzzView.sharePreferences.selectAudienceLabel").format("")} {/* Since the resource string is used in other places, adding empty string here*/}
            </div>
            <SelectControl className="buzz-context-dropdown dropdown"
                           clearable={false}
                           searchable={false}
                           disabled={this.props.disableProgramSelect}
                           value={this.props.selectedContextId}
                           placeholder={S.getLocaleText("common.selectLabel")}
                           options={programData} onChange={this.updateSpecificContext}/>
        </div>;
    },

    renderTeamsDropDown: function () {
        var teamsData = this.props.availableTeams, selectedContextIndex = 0, teamDropDownOptions = [];
        teamsData.forEach(function (team) {
            teamDropDownOptions.push({
                label: team.teamName,
                value: team.teamId,
                teamId: team.teamId
            })
        }, this);

        if (teamsData.length > 0) {
            selectedContextIndex = teamsData.findIndex(function (team) {
                return team.teamId === this.props.selectedTeamId;
            }, this);
            selectedContextIndex = (selectedContextIndex === -1) ? 0 : selectedContextIndex;
        }

        var optionRenderer = function (dropdownItem) {
            if (dropdownItem.value === -1) {
                return (
                    <div className="new-team user-context-item">
                        <AppIcon iconCls={"icon-add2"}/>
                        <div className="item-text">{dropdownItem.label}</div>
                    </div>);
            }
            return (
                <div className="user-context-item">
                    <div className="item-text">{dropdownItem.label}</div>
                </div>);
        };

        return <div className="program-preference" key={"context-" + selectedContextIndex}>
            <div className="share-preference-description text-capitalize">
                {S.getLocaleText("buzzView.sharePreferences.selectTeamLabel")}
            </div>
            <SelectControl className="buzz-context-dropdown dropdown"
                           clearable={false}
                           searchable={false}
                           optionRenderer={optionRenderer}
                           value={this.props.selectedTeamId}
                           options={teamDropDownOptions} onChange={this.updateSpecificTeam}/>
        </div>;
    },

    render: function () {
        var skillData = [], indexOfSkillItemToSelect = 0,
            isMobileDevice = Heuristix.support.isMobilePhone();
        this.props.allowedSkills.forEach(function (skill, index) {
            if (skill.skillId === this.props.selectedSkillId || skill.courseId === this.props.selectedSkillId) {
                indexOfSkillItemToSelect = index;
            }
            skillData.push(skill.name);
        }, this);

        var batchDropDown = this.checkAndDisplayBatchesDropdown();
        var programName = this.props?.programData?.name;
        var programCategoryId = this.props?.programData?.programCategoryId;
        var isNavigatedFromTrainerSkillsViewV2 = this.isNavigatedFromTrainerSkillsViewV2(programCategoryId);
        var ShareTypes = Skilltron.model.BuzzPostItem.ShareTypes;
        var buzzPermission = this.props.user.getBuzzPermissionMetaData();
        var isModuleSpecific = (this.props.shareType===Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE);

        var sharableItems = [],sharableItemIds=[], programSelector = <div className="share-preference-description text-capitalize">
            {S.getLocaleText("buzzView.sharePreferences.shareWithEveryone").format(programName)}
        </div>, specificContextProgramSelector = <div
            className="share-preference-description text-capitalize select-colleague-label">
            {!!isNavigatedFromTrainerSkillsViewV2 
                ? S.getLocaleText("buzzView.sharePreferences.pureSkillSelectAudienceLabel").format(programName) 
                : S.getLocaleText("buzzView.sharePreferences.selectAudienceLabelForLearner").format(programName)}
        </div>, shareOnlyForModule =  <div
            className="share-preference-description text-capitalize select-colleague-label">
            {S.getLocaleText("buzzView.sharePreferences.shareOnlyForModule")}
        </div>;
        if (!programName) {
            programSelector = this.renderProgramsDropDown();
            specificContextProgramSelector = this.renderSpecificContextDropDown();
        }
        if (buzzPermission !== null) {
            if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER) {
                if (this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER)) {
                    sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE);
                    sharableItems.push(
                        <li className="list-item not-clickable email-type-preference-item share-preference-item"
                            onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE} key="1">
                            <SkilltronUI.util.Checkbox cls="enabled-status"
                                                    checked={this.props.shareType === ShareTypes.EVERYONE}/>
                            {programSelector}
                        </li>);
                }
            }
            if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER ||
                buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER) {
                if (this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER) || this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER)) {
                    sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT);
                    sharableItems.push(
                        <li className="list-item not-clickable email-type-preference-item share-preference-item"
                            onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT} key="2">
                            <SkilltronUI.util.Checkbox cls="enabled-status"
                                                    checked={this.props.shareType === ShareTypes.SPECIFIC_CONTEXT}/>
                            <div className="share-preference-description text-capitalize">
                                {!!isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("buzzView.sharePreferences.pureSkillShareWithUsersOfContext") : S.getLocaleText("buzzView.sharePreferences.shareWithUsersOfContextForLearner") }
                            </div>
                            <SkilltronUI.util.Dropdown key={indexOfSkillItemToSelect} ctrCls="buzz-context-dropdown"
                                                    defaultItemIndex={indexOfSkillItemToSelect}
                                                    items={skillData} onSelect={this.updateSkillContext}/>
                            {batchDropDown}
                        </li>);
                }
            }

            if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER) {
                if (this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER)) {
                    sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE);
                    sharableItems.push(<li
                        className="list-item not-clickable email-type-preference-item share-preference-item"
                        onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE} key="3">
                        <SkilltronUI.util.Checkbox cls="enabled-status"
                                                checked={this.props.shareType === ShareTypes.SPECIFIC_AUDIENCE}/>
                        {specificContextProgramSelector}
                        <AppButton buttonLabel={this.getAddColleaguesButtonLabel(ShareTypes.SPECIFIC_AUDIENCE)}
                                buttonCls="text-capitalize select-colleagues" buttonIconCls="icon-add"
                                clickHandler={this.openSearchWidget.bind(this, buzzPermission)}/>
                    </li>);
                }
            } else {
                if (this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER)) {
                    sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE);
                    sharableItems.push(<li
                        className="list-item not-clickable email-type-preference-item share-preference-item"
                        onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE} key="3">
                        <SkilltronUI.util.Checkbox cls="enabled-status"
                                                checked={this.props.shareType === ShareTypes.SPECIFIC_AUDIENCE}/>
                        {specificContextProgramSelector}
                        <AppButton buttonLabel={this.getAddColleaguesButtonLabel(ShareTypes.SPECIFIC_AUDIENCE)}
                                buttonCls="text-capitalize select-colleagues" buttonIconCls="icon-add"
                                clickHandler={this.openSearchWidget.bind(this, buzzPermission)}/>
                    </li>);
                }
            }
        }
        else {
            if (this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER)) {
                sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE);
                sharableItems.push(<li
                    className="list-item not-clickable email-type-preference-item share-preference-item"
                    onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE} key="3">
                    <SkilltronUI.util.Checkbox cls="enabled-status"
                                            checked={this.props.shareType === ShareTypes.SPECIFIC_AUDIENCE}/>
                    {specificContextProgramSelector}
                    <AppButton buttonLabel={this.getAddColleaguesButtonLabel(ShareTypes.SPECIFIC_AUDIENCE)}
                            buttonCls="text-capitalize select-colleagues" buttonIconCls="icon-add"
                            clickHandler={this.openSearchWidget.bind(this, buzzPermission)}/>
                </li>);
            }
        }

        if (this.props.availableTeams.length > 0) {
            if (this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM)) {
                sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM);
                sharableItems.push(this.getTeamSharePreference());
            }
        }
        if (this.props.allowedShareTypes.length > 0 && this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.ALL)) {
            sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.ALL);
            sharableItems.push(<li
                className="list-item not-clickable email-type-preference-item share-preference-item"
                onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.ALL} key="5">
                <SkilltronUI.util.Checkbox cls="enabled-status"
                                        checked={this.props.shareType === ShareTypes.ALL}/>
                {S.getLocaleText("buzzView.sharePreferences.shareWithAllLabel")}
            </li>);
        }

        if (this.props.allowedShareTypes.length > 0 && this.isShareTypeAllowed(Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC)) {
            sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC);
            sharableItems.push(<li
                className="list-item not-clickable email-type-preference-item share-preference-item"
                onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC} key="6">
                <SkilltronUI.util.Checkbox cls="enabled-status"
                                        checked={this.props.shareType === ShareTypes.SPECIFIC}/>
                <div
                    className="share-preference-description text-capitalize select-colleague-label">
                    {S.getLocaleText("buzzView.sharePreferences.SelectedAudienceWithoutContext")}
                </div>
                <AppButton buttonLabel={this.getAddColleaguesButtonLabel(ShareTypes.SPECIFIC)}
                        buttonCls="text-capitalize select-colleagues" buttonIconCls="icon-add"
                        clickHandler={this.openSearchWidget.bind(this, null)}/>
            </li>);
        }

        if (this.props.isTeamSpecific && this.props.shareType === ShareTypes.SPECIFIC_TEAM) {
            sharableItemIds = [Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM];
            sharableItems = [this.getTeamSharePreference()];
        }

        if (this.props.isSpecificUser && this.props.shareType === ShareTypes.SPECIFIC) {
            sharableItemIds = [];
            sharableItems = [];
            return <div className="user-admin-tasks-selector share-preferences-ctr">{sharableItems}</div>;
        }

        if (isModuleSpecific && !this.props.showAllOption) {
            sharableItemIds = [Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE];
            sharableItems = [];
        }

        if (this.props.isForShareModule) {
            sharableItemIds.push(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE);
            sharableItems.push(<li
                className="list-item not-clickable email-type-preference-item share-preference-item"
                onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE} key="7">
                <SkilltronUI.util.Checkbox cls="enabled-status"
                                        checked={this.props.shareType === ShareTypes.SPECIFIC_MODULE}/>
                {shareOnlyForModule}
            </li>);
        }
        this.checkAndUpdateShareType(sharableItemIds);


        return (
            <div className="user-admin-tasks-selector share-preferences-ctr">
                {!isModuleSpecific&&<div
                    className="form-heading small-heading">{S.getLocaleText("buzzView.sharePreferences.shareWithHeading")}</div>}
                <ul>
                    {sharableItems}
                </ul>
            </div>);
    },

    getAddColleaguesButtonLabel: function (shareType) {
        if( this.props.shareType === shareType && this.props.selectedColleaguesCount > 0){
            return S.getLocaleText("buzzView.sharePreferences.addNumberCollegues").format(this.props.selectedColleaguesCount)
        }
        return  S.getLocaleText("buzzView.sharePreferences.addColleguesButtonLabel");
    },

    getTeamSharePreference: function () {
        var selectionText = "";
        var ShareTypes = Skilltron.model.BuzzPostItem.ShareTypes;
        if (this.props.isTeamSpecific) {
            var teamRecord = this.props.availableTeams.find(function (team) {
                return team.teamId === this.props.selectedTeamId;
            }, this);
            var teamName = (teamRecord) ? teamRecord.teamName : "";
            selectionText = <div
                className="share-preference-description text-capitalize select-colleague-label">
                {S.getLocaleText("buzzView.sharePreferences.membersOfTeamLabel").format(teamName)}
            </div>
        } else {
            if (this.props.availableTeams.length === 1 && this.props.availableTeams[0].teamId !== -1) {
                var teamName = this.props.availableTeams[0].teamName;
                selectionText = <div
                    className="share-preference-description text-capitalize select-colleague-label">
                    {S.getLocaleText("buzzView.sharePreferences.membersOfTeamLabel").format(teamName)}
                </div>
            }
            else {
                selectionText = this.renderTeamsDropDown()
            }
        }

        return <li
            className="list-item not-clickable email-type-preference-item share-preference-item"
            onClick={this.selectSharePreference} data-sharetype={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM} key="4">
            <SkilltronUI.util.Checkbox cls="enabled-status"
                                       checked={this.props.shareType === ShareTypes.SPECIFIC_TEAM}/>
            {selectionText}
        </li>;
    },

    isShareTypeAllowed: function (shareType) {
        if (this.props.allowedShareTypes.length > 0) {
            return this.props.allowedShareTypes.contains(shareType);
        }
        else {
            return true;
        }
    },

    openSearchWidget: function (buzzPermission) {
        if (buzzPermission) {
            this.props.onColleagueSelection(buzzPermission.postAt, buzzPermission.postTo);
        } else {
            this.props.onColleagueSelection(Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC, null);
        }
    },

    updateSkillContext: function (selectedSkill, data, index) {
        this.props.onSkillSelection(selectedSkill, index);
    },

    updateBatchContext: function (selectedBatch, data, index) {
        this.props.onBatchSelection(selectedBatch.batchId);
    },

    updateProgramContext: function (selecteProgram, data, index) {
        this.props.onProgramSelection(selecteProgram.programId);
    },

    updateSpecificContext: function (selecteProgram) {
        this.props.onSpecificUserContextChange(selecteProgram.programId);
    },

    updateSpecificTeam: function (selectedTeam) {
        this.props.onTeamSelection(selectedTeam.teamId);
    },

    checkAndUpdateShareType: function (sharableItemIds) {
        var currentShareType = sharableItemIds.find(function (item) {
            return item === this.props.shareType
        },this);
        if(sharableItemIds.length > 0 && !currentShareType)
        {
            this.props.onSharePreferenceChange(sharableItemIds[0]);
        }
    }
});
