Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ThumbnailImage=React.createClass({
    propTypes:{
        imageUrl:React.PropTypes.string,
        renderText: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        uniqueId: React.PropTypes.string
    },

    getDefaultProps:function() {
        return {
            imageUrl:null,
            renderText:"",
            ctrCls: "",
            uniqueId: ""
        }
    },

    getInitialState: function () {
      return {
          imageLoaded: true
      }
    },

    render: function () {
        var toLoadImage = this.props.imageUrl && this.state.imageLoaded;
        var toRender = "";
        if(toLoadImage) {
            toRender = <div className={"round-thumbnail corp-thumbnail-image {0}".format(this.props.ctrCls)} title={this.props.renderText}>
                            <SkilltronUI.util.SlickImage ctrCls="thumbnail-image" imageUrl={this.props.imageUrl} onError={this.onImageError} uniqueId={this.props.uniqueId}/>
                        </div>
        } else {
            toRender = <div className={"round-thumbnail corp-thumbnail-image {0}".format(this.props.ctrCls)} title={this.props.renderText}>
                        <div className="thumbnail-name" data-dz-unique-id={this.props.uniqueId ? this.props.uniqueId : undefined}>
                            {Skilltron.model.User.getProfileAlias(this.props.renderText ? this.props.renderText : "")}
                        </div>
                    </div>
        }
        return toRender;
    },

    onImageError: function () {
        this.setState({
            imageLoaded: false
        })
    }

});