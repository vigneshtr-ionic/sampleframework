import React, {PropTypes} from "react";
import {connect} from "react-redux";
import withScrollList from "../../components/hoc/scrollbar/withScrollList";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";

const ProgramListView = (props) => {
    const {programs, user, userContext, includeFiltersInResponse, onProgramDeletion} = props;

    return <ul className="corp-program-list">
        {programs.map((program) =>
            <SkilltronUI.view.programs.CorporateTrainerProgramItem
                key={program.programId}
                user={user}
                editable={program.authorUserId === user.userId && !includeFiltersInResponse}
                programData={program}
                onProgramDeletion={onProgramDeletion}
                userContext={userContext}
            />)}
    </ul>
}

ProgramListView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    includeFiltersInResponse: PropTypes.bool,
    onProgramDeletion: PropTypes.func
}

ProgramListView.defaultProps = {
    includeFiltersInResponse: false,
    onProgramDeletion: Utils.emptyFn
}

const mapStateToProps = state => {
    const programList = state.program?.programs?.map((program) => new Skilltron.model.Program(program));
    return {...state.program, programs: programList};
}

export default connect(mapStateToProps, null)(withScrollList(ProgramListView, TRAINER_LIST_SCREEN_TYPE.PROGRAM));
