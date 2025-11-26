/**
 * Created by ragu on 25-10-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.TagDisplay = React.createClass({
    propTypes:{
        tagText:React.PropTypes.string.isRequired
    },

    render:function()
    {
        return <div className="skill-tag"><span title={this.props.tagText} className="skill-tag-text">{this.props.tagText}</span></div>;
    }
});
