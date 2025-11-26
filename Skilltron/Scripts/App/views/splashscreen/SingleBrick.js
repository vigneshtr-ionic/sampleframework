Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.SplashScreen");

SkilltronUI.view.SplashScreen.Brick = React.createClass({

  propTypes: {
    half: React.PropTypes.bool,
    fixed: React.PropTypes.bool,
    bcolor: React.PropTypes.string,
    bdelay: React.PropTypes.string,
    bWidth: React.PropTypes.string
  },
  getDefaultProps: function() {
    return {
      half: false, //Switch if the brick is a half-sized brick
      fixed: false, //Switch if the brick is animated or fixed
      bcolor: "transparent", //Color of each brick
      bdelay: "0s", //Time to start the brick animation
      bWidth: "" // Incase the brick has an unusual width
    };
  },

  render: function() {
    return (
      <div className={this.getBrickClass()} style={this.getBrickStyle()} />
    );
  },
  getBrickClass: function() {
    var brickClass = "brick";
    if (this.props.half) {
      brickClass = brickClass + " half";
    }
    if (!this.props.fixed) {
      brickClass = brickClass + " animated";
    }
    return brickClass;
  },
  getBrickStyle: function() {
    var brickStyle = {
      backgroundColor: this.props.bcolor
    };
    if (this.props.bWidth) {
      brickStyle.width = this.props.bWidth;
    }
    if (!this.props.fixed) {
      brickStyle.animationDelay = this.props.bdelay;
    }
    return brickStyle;
  },
});
