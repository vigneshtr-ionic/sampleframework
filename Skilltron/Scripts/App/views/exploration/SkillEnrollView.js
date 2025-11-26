Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.SkillEnrollView = React.createClass({
    propTypes: {
        skillItem: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onCompetencySelection: React.PropTypes.func,
        disabled: React.PropTypes.bool,
        selectable: React.PropTypes.bool,
        includeEnrolButton: React.PropTypes.bool,
        onSelect: React.PropTypes.func,
        onPreview: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCompetencySelection: Utils.emptyFn,
            onSelect: Utils.emptyFn,
            disabled: false,
            selectable: true,
            includeEnrolButton: false,
            onPreview: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            isSelected: this.props.selected,
            errorText: "",
            showErrorMessage: false
        }
    },

    render: function () {
        var clickHandler = this.toggleSelection, cls = "skill-item-container list-item", selectedIndicator,
            errorMessageOverlay = "", enrolledLabel = "";
        if (this.props.disabled) {
            cls += " not-clickable list-item-disabled";
        }

        if (!this.props.skillItem.isAlreadyEnrolled()) {
            cls += " can-enrol";
            if (this.props.selectable) {
                cls += " selectable";
            }
            if (this.props.skillItem.isSelected()) {
                cls += " is-selected clickable";
                selectedIndicator = (
                    <div onClick={clickHandler}>
                        <AppIcon iconCls="icon-correct" ctrCls="selection-indicator selected"/>
                    </div>);
            } else {
                selectedIndicator = <div className="selection-indicator blank-selection" onClick={clickHandler}/>
            }
        } else {
            enrolledLabel = (
                <div className="ribbon-box">
                    <div className="ribbon-text">
                        {"Added"}
                    </div>
                </div>);
            // cls += " not-clickable";
        }

        if (this.state.showErrorMessage) {
            errorMessageOverlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="enroll-error-message">
                    {this.state.errorText}
                    <AppButton buttonCls="" buttonLabel="common.okayButton" buttonIconCls="icon-okay"
                               clickHandler={this.hideErrorMessage}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        if (!this.props.skillItem.isMandatory) {
            cls += " non-compulsory"
        }
        var svgImageCls = (Skilltron.app.SimpleFileHelper.isSVGImage(this.props.skillItem.getPosterImage())) ? "svg-image" : "";
        return (
            <li className={cls} onClick={this.navigateToSkillPage}>
                <div className="position-relative top-container">
                    <SkilltronUI.util.SlickImage ctrCls={"skill-poster-image " + svgImageCls}
                                                 imageUrl={this.props.skillItem.getPosterImage()}/>
                    {!this.props.skillItem.isMandatory ? "" :
                        <div
                            className="mandatory-indicator">{S.getLocaleText("mySkillsView.skillItemMandatoryText")}</div>}
                    {selectedIndicator}
                </div>
                <div className="bottom-container">
                    <div className="skill-name" data-placement="auto-right" title={this.props.skillItem.name}>
                        {this.props.skillItem.name}
                    </div>
                    <div className="skill-modules-details">
                        {/*<div className="module-count-label">{"No. of {0}".format(S.getLocaleText("common.modules"))}</div>*/}
                        <div
                            className="module-count-value">{"{0} {1}".format(this.props.skillItem.modulesCount, S.getLocaleText("common.modules"))}</div>
                    </div>
                </div>
                {/*this.getCompetencyDropdown()*/}
                {!this.props.includeEnrolButton ? "" :
                    <SkilltronUI.view.exploration.EnrolButton onEnrol={this.enrollUser}/>}
                {errorMessageOverlay}
                {enrolledLabel}
            </li>);
    },

    toggleSelection: function (e) {
        e.stopPropagation();
        if (this.props.selectable) {
            if (this.props.skillItem.isAlreadyEnrolled() && this.props.skillItem.isSelected()) {
                var me = this;
                var checkAndUnEnrollFromSkillOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/checkAndUnEnrollFromSkill/{0}"
                        .format(this.props.skillItem.skillId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (responseText) {
                        var status = JSON.parse(responseText);
                        if (status) {
                            me.props.skillItem.setEnrolled(false); // User has now unenrolled from this skill
                            me.props.skillItem.setSelected(false);
                            me.setState({}, function () {
                                me.props.onSelect(me.props.skillItem.skillId, me.props.skillItem.isSelected(), false);
                            });
                        } else {
                            me.setState({
                                showErrorMessage: true,
                                errorText: S.getLocaleText("mySkillsView.messages.unenrollNotAllowedMessage")
                            })
                        }
                    }
                });
                checkAndUnEnrollFromSkillOperation.submitRequest();
            } else {
                var isCurrentSelected = this.props.skillItem.isSelected();
                this.props.skillItem.setSelected(!isCurrentSelected);
                this.setState({}, function () {
                    this.props.onSelect(this.props.skillItem.skillId, this.props.skillItem.isSelected(), false);
                });
            }
        } else {
            this.setState({
                showErrorMessage: true,
                errorText: S.getLocaleText("mySkillsView.messages.mandatorySkillMessage")
            })
        }
    },
    /*
    getCompetencyDropdown: function () {
        var competencyLevels = this.props.skillItem.getCompetencyLevels();
        var chosenCompetencyObject = competencyLevels.find(function (item) {
            return item.level === this.props.skillItem.getCurrentCompetencyLevel();
        }, this) || competencyLevels[0]; // If not already set, choose the first level
        return (
            <div>
                <div className="proficiency-label">Your Proficiency</div>
                <div className="competency-dropdown">
                    <div className="competency-label">
                        {chosenCompetencyObject.levelName}
                    </div>
                    <div className={"change-competency"} onClick={this.enableCompetencySelector}>
                        Change
                    </div>
                </div>
            </div>
        );
    },
    */

    hideErrorMessage: function (e) {
        e.stopPropagation();
        this.setState({
            showErrorMessage: false
        });
    },

    enrollUser: function (onComplete) {
        var learnersToAdd = {
            skills: [{
                skillId: this.props.skillItem.skillId,
                competencyLevel: this.props.skillItem.getCurrentCompetencyLevel()
            }],
            userContext: Skilltron.app.AppHelper.UserContexts.LEARNER
        };
        var me = this;
        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapSpecificSkillsToUser"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                var result = JSON.parse(data);
                onComplete();
            }
        });
        saveNewLearnersOperation.submitRequest();
    },

    navigateToSkillPage:function () {
        // click handler invoked on clicking LocalizedOverlay
        if(!this.state.showErrorMessage){
            this.props.onPreview(this.props.skillItem.skillId);
        }
    }
    /*
    enableCompetencySelector: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.props.onCompetencySelection(null, this.props.skillItem);
    }
    */


});
