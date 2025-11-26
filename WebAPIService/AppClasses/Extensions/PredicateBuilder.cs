using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Web;

namespace WebApiService.AppClasses.Extensions
{
    public static class PredicateBuilder
    {
        /// <summary>
        /// Expression for combining two lambda bool expression to one expression
        /// using Or conditional operator
        /// </summary>
        /// <typeparam name="T">Lambda function parameter type</typeparam>
        /// <param name="expr1">Lambda expression left</param>
        /// <param name="expr2">Lambda expression right</param>
        /// <returns>Expression</returns>
        public static Expression<Func<T, bool>> Or<T> (this Expression<Func<T, bool>> expr1, Expression<Func<T, bool>> expr2)
        {
            var resultExpBody = expr2.Body.Replace(expr2.Parameters[0], expr1.Parameters[0]);
            return Expression.Lambda<Func<T, bool>>(Expression.OrElse(expr1.Body, resultExpBody), expr1.Parameters);
        }

        public static Expression<Func<T, bool>> And<T>(this Expression<Func<T, bool>> expr1, Expression<Func<T, bool>> expr2)
        {
            var resultExpBody = expr2.Body.Replace(expr2.Parameters[0], expr1.Parameters[0]);
            return Expression.Lambda<Func<T, bool>>(Expression.AndAlso(expr1.Body, resultExpBody), expr1.Parameters);
        }

        public static Expression Replace(this Expression expr, Expression searchExpr, Expression replaceExpr)
        {
            return new ReplaceVisitor(searchExpr, replaceExpr).Visit(expr);
        }
    }

    internal class ReplaceVisitor : ExpressionVisitor
    {
        private readonly Expression from, to;
        public ReplaceVisitor(Expression from, Expression to)
        {
            this.from = from;
            this.to = to;
        }
        public override Expression Visit(Expression node)
        {
            return node == from ? to : base.Visit(node);
        }
    }
}