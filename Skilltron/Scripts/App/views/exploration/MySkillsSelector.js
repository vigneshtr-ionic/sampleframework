    Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.MySkillsSelector = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        groupedSkills: React.PropTypes.array,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        enrollmentMode: React.PropTypes.bool,
        onSkillSelectionChange: React.PropTypes.func,
        onSkillPreview: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            groupedSkills: [],
            onSkillSelectionChange: Utils.emptyFn,
            enrollmentMode: false,
            onSkillPreview: Utils.emptyFn
        };
    },

    render: function () {
        var toRender = this.getSortedSkillGroups().map(function (skillGroup) {
            var programId = skillGroup.values[0].programId;
            return (
                <SkilltronUI.view.skills.ProgramWithSkillsView key={programId}
                                                               user={this.props.user}
                                                               userContext={this.props.userContext}
                                                               skills={skillGroup.values}
                                                               collapsable={false}
                                                               enrollmentMode={this.props.enrollmentMode}
                                                               programName={JSON.parse(skillGroup.key)}
                                                               onSkillPreview={this.props.onSkillPreview}
                                                               onSkillSelectionChange={this.props.onSkillSelectionChange}/>
            );
        }, this);

        return (
            <ul className={"my-skills-selector " + this.props.ctrCls}>
                {toRender}
            </ul>
        );
    },

    getSortedSkillGroups: function () {
        var sortedSkillGroups = [].concat(this.props.groupedSkills);
        sortedSkillGroups.sort(function (skillGroupA, skillGroupB) {
            var programNameA = JSON.parse(skillGroupA.key).toLowerCase(),
                programNameB = JSON.parse(skillGroupB.key).toLowerCase();
            // console.log("programNameA = {0}; programNameB = {1}".format(programNameA, programNameB));
            return programNameA < programNameB ? -1 : programNameA > programNameB ? 1 : 0;
        });
        return sortedSkillGroups;
    }

});
