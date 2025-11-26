Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzPostArtifactDisplay = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        artifact: React.PropTypes.object.isRequired
    },

    getDefaultProps: function(){
        return {
            ctrCls: ""
        }
    },

    render: function(){
        var artifact = this.props.artifact;
        return (
            <div className="buzz-artifact-ctr">
                <div className="buzz-artifact-thumbnail-ctr" style={{ backgroundImage: 'url({0})'.format(artifact.thumbnail) }}></div>
                <div className="buzz-artifact-info-ctr">
                    <span className="buzz-artifact-title">{artifact.title}</span>
                    <span className="buzz-artifact-desc">{artifact.description}</span>
                    <img className="buzz-artifact-source-img" src={artifact.sourceImage}/>
                </div>
            </div>
        );
    }
});