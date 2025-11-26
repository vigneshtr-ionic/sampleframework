import React, {Component, PropTypes} from "react";
import MicroExperienceType from "../../../model/microExperience/MicroExperienceType";
import BetaTag from "../../../components/BetaTag";

class MicroExperienceTypeSelectionView extends Component {
    constructor(props) {
        super(props);

        this.state = {
            selectedType: MicroExperienceType.OJT
        }
    }

    getTypeData = () => {
        return [
            {
                type: MicroExperienceType.OJT,
                title: S.getLocaleText("microExperiences.supervisedOjt"),
                description: S.getLocaleText("microExperiences.ojtDescription"),
                imageName: "ojt",
                isDisabled: false
            },
            {
                type: MicroExperienceType.SALES_PITCH,
                title: S.getLocaleText("microExperiences.salesPitch"),
                description: "",
                imageName: "guided-floor-training",
                isDisabled: true
            },
            {
                type: MicroExperienceType.GUIDED_FLOOR_TRAINING,
                title: S.getLocaleText("microExperiences.guidedFloorTraining"),
                description: "",
                imageName: "sales-pitch",
                isDisabled: true
            }
        ]
    }

    onClickContinue = () => {
        Skilltron.app.AppHelper.navigateToUrl("/t/microExperiences/creation")
    }

    onSelectType = (type) => {
        this.setState({
            selectedType: type
        })
    }

    renderTypeCard = (typeItem, isBeta) => {
        const {type, title, description, imageName, isDisabled} = typeItem;        
        const isActive = type === this.state.selectedType;
        const showBetaTag = (type === MicroExperienceType.OJT && isBeta);
        return <div key={type}
                    className={`micro-experience-type-item ${isActive ? "active" : ""} ${isDisabled ? "disabled" : ""}`}
                    onClick={() => isDisabled ? Utils.emptyFn() : this.onSelectType(type)}>
            <div className={"selection-indicator"}/>

            {showBetaTag && (<BetaTag tagCls = "ojt-beta-tag"/>)}

            <div className={"micro-experience-type-image"}>
                <img src={`Images/illustrations/${imageName}.svg`}/>
            </div>
            <div className={"micro-experience-type-container"}>
                <div className={"micro-experience-type-title"}>
                    {title}
                </div>
                <div className={"micro-experience-type-desc"}>
                    {description}
                </div>
            </div>
        </div>
    }

    renderHeader = () => {
        return <div className={"full-screen-header"}>
            <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon init-poisitioned-backbtn"}
                                                    onBack={this.props.onCancel}/>
            <div
                className={"header-title micro-experience-selection-header-title"}>
                {S.getLocaleText("microExperiences.creation")}
            </div>
        </div>
    }

    renderContinueButton = () => {
        return (
            <AppButton
                buttonLabel={S.getLocaleText("common.continue")}
                buttonCls="action "
                clickHandler={this.onClickContinue}/>
        )
    }

    render() {
        const {user} = this.props;
        const ojtConfig = user.getOjtConfig();
        const isBeta = ojtConfig?.isBeta || false;
        return (
            <div
                className={"app-form-container row v-span-viewport-below-top-bar micro-experience-selection-container"}>
                {this.renderHeader()}
                <div className={"micro-experience-selection-container micro-experience-selection-inner-container"}>
                    <div
                        className={"micro-experience-selection-title"}> {S.getLocaleText("microExperiences.selectType")} </div>
                    <div className={"micro-experience-types-container"}>
                        {this.getTypeData().map(typeItem => this.renderTypeCard(typeItem, isBeta))}
                    </div>
                    {this.renderContinueButton()}
                </div>
            </div>
        )
    }
}

MicroExperienceTypeSelectionView.propTypes = {
    user: PropTypes.object,
    userContext: PropTypes.number,
    ctrCls: PropTypes.string
}

export default MicroExperienceTypeSelectionView;
