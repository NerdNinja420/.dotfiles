import { StyleSheet, Text, View } from "react-native";

export default function App() {
  return (
    <View style={styles.root}>
      <Text style={styles.title}>__NAME__</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, alignItems: "center", justifyContent: "center", backgroundColor: "#0f0f0f" },
  title: { color: "#ffffff", fontSize: 24, fontWeight: "700" },
});
