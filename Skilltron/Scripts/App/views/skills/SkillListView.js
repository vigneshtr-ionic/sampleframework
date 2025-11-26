import React, {PropTypes} from "react";
import {connect} from "react-redux";
import withScrollList from "../../components/hoc/scrollbar/withScrollList";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";

const SkillListView = (props) => {
    const {
        skills,
        programId,
        user,
        userContext,
        includeFiltersInResponse,
        onSkillDeletion,
        showDeleteConfirmationPopup
    } = props;

    return <ul className="corp-program-list">
        {skills.map((skill) =>
            <SkilltronUI.view.skills.CorporateTrainerSkillItem
                key={skill.skillId}
                skillData={new Skilltron.model.Skill(skill)}
                programId={programId}
                editable={user.canAddSubjects()}
                userContext={userContext}
                onSkillDeletion={() => onSkillDeletion(skill.skillId)}
                isLoading={false}
                showDeleteConfirmation={showDeleteConfirmationPopup}
            />)}
    </ul>
}

SkillListView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    includeFiltersInResponse: PropTypes.bool,
    onProgramDeletion: PropTypes.func
}

SkillListView.defaultProps = {
    includeFiltersInResponse: false,
    onProgramDeletion: Utils.emptyFn
}

const mapStateToProps = state => {
    return state.skill;
}

export default connect(mapStateToProps, null)(withScrollList(SkillListView, TRAINER_LIST_SCREEN_TYPE.SKILL));
