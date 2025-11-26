Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.course");

SkilltronUI.view.course.CourseEnrollView = React.createClass({
    propTypes: {
        courseItem: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        selectable: React.PropTypes.bool,
        onSelect: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onSelect: Utils.emptyFn,
            selectable: true
        };
    },

    render: function () {
        var clickHandler = Utils.emptyFn, cls = "skill-item-container list-item";
        if (this.props.selectable) {
            cls += " selectable";
            clickHandler = this.triggerSelection;
        } else {
            cls += " not-clickable";
        }
        return (
            <li className={cls} onClick={clickHandler}>
                <div className="skill-name" data-placement="auto-right" title={this.props.courseItem.name}>
                    {this.props.courseItem.name}
                </div>
                <SkilltronUI.util.SlickImage ctrCls="skill-poster-image" imageUrl={this.props.courseItem.getPosterImage()}/>
            </li>);
    },

    triggerSelection: function () {
        this.props.onSelect(this.props.courseItem);
    }

});
