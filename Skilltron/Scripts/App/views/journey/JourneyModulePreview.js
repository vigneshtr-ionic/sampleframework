Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyModulePreview = React.createClass({
    propTypes: {
        journeyPrograms: React.PropTypes.array,
        onCancel: React.PropTypes.func,
        onProceed: React.PropTypes.func,
        allowedSkillIds: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            journeyPrograms: [],
            onCancel: Utils.emptyFn,
            onProceed: Utils.emptyFn,
            allowedSkillIds: []
        };
    },

    getInitialState: function () {
        return {
            journeyPrograms: [].concat(this.props.journeyPrograms).reverse()
        };
    },

    render: function () {
        var me = this, selectedProgramCount = 0;
        var journeyPrograms = this.state.journeyPrograms;
        if (this.props.allowedSkillIds.length > 0) {
            journeyPrograms = journeyPrograms.filter(function (program) {
                return this.props.allowedSkillIds.contains(program.skillId)
            }, this);
        }
        var moduleCollection = journeyPrograms.map(function (journeyItem, i) {
            if (journeyItem.isJourneyModuleSelected()) {
                selectedProgramCount++;
            }
            return (
                <li key={journeyItem.moduleId} className="classroom-detail preview-module">
                    <div className="module-heading">
                        <AppIcon iconCls={journeyItem.getModuleTypeIcon()} ctrCls="module-type-icon"/>
                        <div className="module-name" title={journeyItem.name}>
                            {journeyItem.name}
                        </div>
                    </div>
                    <SkilltronUI.util.Checkbox cls="" checked={journeyItem.isJourneyModuleSelected()}
                                               onCheckboxChange={function (value) {
                                                   journeyItem.setSelectedStatus(!value);
                                                   me.setState({});
                                               }}/>
                </li>
            );
        }, this);
        var proceedBtnLbl = "";
        if(selectedProgramCount === 1) {
            proceedBtnLbl = S.getLocaleText("skillDetailedView.journey.proceedLbl_1").format(selectedProgramCount)
        } else if(selectedProgramCount === 0) {
            proceedBtnLbl = S.getLocaleText("common.proceed")
        } else {
            proceedBtnLbl = S.getLocaleText("skillDetailedView.journey.proceedLbl_n").format(selectedProgramCount)
        }
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="journey-planner-overlay cost-confirmation-overlay">
                <div className="classroom-module-container">
                    <div className="heading-text cost-approval-heading">
                        {S.getLocaleText("skillDetailedView.journey.selectedModulesHeading")}
                    </div>
                    <ul className="class-room-wrapper">
                        {moduleCollection}
                    </ul>
                    <div className="button-container">
                        <AppButton buttonLabel="common.cancelButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-wrong"
                                   clickHandler={this.props.onCancel}
                        />
                        <AppButton buttonLabel={proceedBtnLbl}
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-correct"
                                   clickHandler={this.props.onProceed}
                        />
                    </div>
                    {/*<AppButton buttonCls="close-popup secondary-button"
                               clickHandler={this.props.onCancel}
                               buttonIconCls="icon-close-delete"/>*/}
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    }

});
