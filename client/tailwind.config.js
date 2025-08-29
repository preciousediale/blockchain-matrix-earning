/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    "./src/**/*.{js,jsx,ts,tsx}",
  ],
  theme :{
    extend: {
      gradients: {
        'gradient-radial': 'radial-gradient(circle, #0D192F,rgb(22, 28, 44), #000000)',
        'gradient-custom': 'linear-gradient(90deg, #0D192F 0%, rgba(101,1,255,255) 100%)', // Custom gradient
      },
      colors: {
      primary: {
      DEFAULT: "#01FFFF",
      100: "rgba(145, 209, 255, 0.2)",
      200: "#161C2C"
      },
      secondary: {
        DEFAULT: "#C9FF80",
        100: "#0D192F",
        200: "#161C2C",
      },
      black: {
        DEFAULT: "#000",
        100: "#1E1E2D",
        200: "#232533",
      },
      gray: {
        DEFAULT: "#CDCDE0",
        100:"rgba(205, 205, 224, 0.55)"
      },
    },
    fontFamily: {
      plight: ["Poppins-Light", "sans-serif"],
      pregular: ["Poppins-Regular", "sans-serif"],
      pmedium: ["Poppins-Medium", "sans-serif"],
      psemibold: ["Poppins-SemiBold", "sans-serif"]
    },},
  },
  plugins: [],
}
