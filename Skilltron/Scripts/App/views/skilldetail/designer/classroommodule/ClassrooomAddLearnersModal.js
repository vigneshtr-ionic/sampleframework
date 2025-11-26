import React, { Component } from "react";

class ClassroomAddLearnersModal extends Component {
    constructor(props) {
        super(props);
        this.state = {
            AddLearnersOption: 0,
            showToolTip: false,
        };
    }

    getOptionsForAddLearners = () => {
        var publishOptions = [
            {
                value: 1,
                label: S.getLocaleText(
                    "moduleDetailedView.modulepublish.selectedUnderSkill"
                ),
                content: (
                    <div className={"selection-button-container"}>
                        <AppButton
                            buttonCls={
                                "user-selection-btn cancellation secondary-button"
                            }
                            buttonLabel={S.getLocaleText(
                                "moduleDetailedView.modulepublish.selectLearnerBtnText"
                            )}
                            clickHandler={this.props.openUserSelection}
                            buttonData={1}
                        />
                    </div>
                ),
            },
            {
                value: 2,
                label: S.getLocaleText(
                    "moduleDetailedView.modulepublish.selectedacrosscompany"
                ),
                content: (
                    <div className="input-group import-btn-container">
                        <AppButton
                            buttonLabel={S.getLocaleText(
                                "moduleDetailedView.modulepublish.selectLearnerBtnText"
                            )}
                            buttonCls={"user-selection-btn secondary-button"}
                            clickHandler={this.props.openAllUserSelection}
                        />

                        <div className="input-group-addon">
                            <span onClick={this.showHideToolTip}>
                                <AppIcon
                                    ctrCls="clickable-icon"
                                    iconCls="icon-questions"
                                    buttonCls={"import-info"}
                                />
                            </span>
                        </div>
                        {this.state.showToolTip && (
                            <div className="position-relative">
                                <span className="app-tooltip download-tip">
                                    {S.getLocaleText(
                                "skillDetailedView.creation.allLearnersButtonToolTipmsg"
                            )}
                                </span>
                            </div>
                        )}
                    </div>
                ),
            },
            {
                value: 3,
                label: S.getLocaleText(
                    "skillDetailedView.creation.importingUsers"
                ),
                content: (
                    <div className={"selection-button-container"}>
                        <SkilltronUI.util.UserImportButton
                            ctrCls={
                                "user-selection-btn add-participant-btn secondary-button"
                            }
                            buttonLabel={S.getLocaleText(
                                "skillDetailedView.creation.importUsersLabel"
                            )}
                            buttonData={3}
                            clickHandler={this.props.openFileSelector}
                            toolTipLabel={S.getLocaleText(
                                "skillDetailedView.creation.downloadUserImportTemplate"
                            )}
                        />
                    </div>
                ),
            },
        ];

        return publishOptions;
    };

    showHideToolTip = () => {
        this.setState({
            showToolTip: !this.state.showToolTip,
        });
    };

    setAddLearnersOption = (selectedOption) => {
        this.setState({
            AddLearnersOption: selectedOption.value,
        });
    };

    renderAddUsersOptions = () => {
        return (
            <div className="col-xs-10 advance-setting-alert addLearners-alert">
                <div className={"popup-heading"}>
                    <div className={"heading-text"}>
                        {S.getLocaleText(
                            "skillDetailedView.creation.publishOptionHeading"
                        )}
                    </div>

                    <div className={"heading-close-btn"}>
                        <AppButton
                            buttonCls={"close-icon secondary-button"}
                            buttonLabel={"+"}
                            clickHandler={this.props.onClose}
                        />
                    </div>
                </div>
                <div className={"radio-btn-wrapper"}>
                    <SkilltronUI.util.RadioGroup
                        key={1}
                        options={this.getOptionsForAddLearners()}
                        onChange={this.setAddLearnersOption}
                        value={this.state.AddLearnersOption}
                    />
                </div>
            </div>
        );
    };

    render() {
        return (
            <div className={"modal-overlay"}>
                {this.renderAddUsersOptions()}
            </div>
        );
    }
}

ClassroomAddLearnersModal.propTypes = {
    onClose: React.PropTypes.func,
    openFileSelector: React.PropTypes.func,
    openAllUserSelection: React.PropTypes.func,
    openUserSelection: React.PropTypes.func,
};

ClassroomAddLearnersModal.defaultProps = {
    onClose: Utils.emptyFn,
    openFileSelector: Utils.emptyFn,
    openUserSelection: Utils.emptyFn,
    openAllUserSelection: Utils.emptyFn,
};

export default ClassroomAddLearnersModal;
