import { Component } from "react";

const withJourneyelementCard = (WrapperComponent) => {
    return class extends Component {
        constructor(props) {
            super(props);
        }

        getTypesForSurveyAndFeedback = () => {
            return [
                {
                    moduleType: "endOfSurvey",
                    typeName: S.getLocaleText('common.survey')
                },
                {
                    moduleType: "feedback",
                    typeName: S.getLocaleText("skillDetailedView.journey.feedback")
                },
                {
                    moduleType: "survey",
                    typeName: S.getLocaleText("skillDetailedView.journey.survey")
                },
            ]
        }

        getDetailByModuleType = (type)  => {
            var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type);
            types = types.concat(this.getTypesForSurveyAndFeedback());
            var typeName = "";
            types.forEach(function (item) {
                if(item.moduleType === type) {
                    typeName = item.typeName
                }
            });
            return typeName;
        }

        render() {
            return <WrapperComponent 
                        {...this.props}
                        getDetailByModuleType={this.getDetailByModuleType}
                        />
        }
    }
}


export default withJourneyelementCard;