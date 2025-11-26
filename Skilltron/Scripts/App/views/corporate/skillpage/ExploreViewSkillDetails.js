Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.ExploreViewSkillDetails = React.createClass({

    propTypes: {
        skillDetail: React.PropTypes.object.isRequired,
        skillUserList: React.PropTypes.object.isRequired,
        moduleDetails: React.PropTypes.object.isRequired,
    },

    getDefaultState: function () {
        return {
        };
    },

    componentDidMount: function() {

    },

    render: function () {
            return (
                <div className="skill-title">
                    {this.props.skillDetail.skill.name}
                </div>
            )
    },

});
