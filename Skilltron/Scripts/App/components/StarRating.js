import React, { Component, PropTypes } from 'react';
import Star from './Star';
import "../../../Styles/scss/StarRating.scss";
import withUniqueId from './hoc/uniqueIdForComponents/withUniqueId';

class StarRating extends Component {
  constructor(props) {
    super(props);

    this.state = {
      currentHoveredStarIndex: props.rating,
    };
  }

  componentDidUpdate(prevProps) {
    if (prevProps.rating !== this.props.rating) {
      this.setState({ currentHoveredStarIndex: this.props.rating });
    }
  };

  handleStarClick = (index) => {
    if(this.props.rating) return  //already given the rating user not allowed to give again
    this.props.onChange(index);
  };

  handleStarMouseEnter = (index) => {
    if(this.props.rating) return
    this.setState({ currentHoveredStarIndex: index });
  };

  handleStarMouseLeave = () => {
    if(this.props.rating) return
    this.setState({ currentHoveredStarIndex: this.props.rating });
  };

  renderStars = () => {
    let starsArr = [];
    const { total, rating } = this.props;
    const { currentHoveredStarIndex } = this.state;
    const colorIndex = currentHoveredStarIndex || rating;

    for (let index = 1; index <= total; index++) {
      const isStarActive = index <= (currentHoveredStarIndex || rating);
      starsArr.push(
        <Star
          key={index}
          index={index}
          isActive={isStarActive}
          colorIndex={colorIndex}
          onClick={() => this.handleStarClick(index)}
          onMouseEnter={() => this.handleStarMouseEnter(index)}
          onMouseLeave={this.handleStarMouseLeave}
          isAlreadyRated={!!this.props.rating}
        />
      );
    }

    return starsArr;
  };

  render() {
    return <div className={"starRating"}>
      {this.renderStars()}
    </div>;
  }
}

StarRating.propTypes = {
  total: PropTypes.number,
  rating: PropTypes.number,
  onChange: PropTypes.func.isRequired,
};

StarRating.defaultProps = {
  total: 5,
  rating: -1,
};

export default withUniqueId(StarRating, "star-rating-1743701202530");
